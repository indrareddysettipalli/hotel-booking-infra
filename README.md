# Hotel Booking - DevOps Assessment

Terraform for `Internet -> ALB -> ECS Fargate -> RDS PostgreSQL` (dev and prod), plus a local PostgreSQL setup with migrations, seed data, indexing, and backup/restore scripts.

## Repo layout

```
.
├── docker-compose.yml
├── .env.example
├── db/
│   ├── migrations/
│   │   ├── 001_create_tables.sql
│   │   └── 002_create_indexes.sql
│   └── seed/
│       └── 003_seed_data.sql
├── scripts/
│   ├── backup.sh
│   └── restore.sh
├── backups/
├── infra/
│   ├── modules/
│   │   ├── network/
│   │   ├── ecs/
│   │   └── rds/
│   ├── envs/
│   │   ├── dev/
│   │   └── prod/
│   └── ci/
│       └── backend_override.tf
└── .github/workflows/
    └── terraform-plan.yml
```

## Terraform

### Environments

| Setting                   | dev          | prod         |
|---------------------------|--------------|--------------|
| State key                 | `dev/terraform.tfstate` | `prod/terraform.tfstate` |
| Fargate CPU / memory      | 256 / 512    | 512 / 1024   |
| ECS desired tasks         | 1            | 2            |
| RDS instance              | db.t4g.micro | db.m6g.large |
| RDS storage (start / max) | 20 / 50 GB   | 100 / 500 GB |
| RDS Multi-AZ              | false        | true         |
| Backup retention          | 3 days       | 14 days      |
| Deletion protection       | false        | true         |
| Final snapshot on delete  | skipped      | taken        |

RDS is in private subnets with `publicly_accessible = false`. Its security group allows port 5432 only from the ECS security group.

### Run with AWS credentials

```bash
cd infra/envs/dev
terraform fmt -check -recursive ../..
terraform init
terraform validate
terraform plan -refresh=false
```

### Run without an AWS account (plan-only)

```bash
cd infra/envs/dev

export AWS_ACCESS_KEY_ID=dummy
export AWS_SECRET_ACCESS_KEY=dummy
export TF_VAR_plan_only=true

cp ../../ci/backend_override.tf .
terraform fmt -check -recursive ../..
terraform init
terraform validate
terraform plan -refresh=false
rm backend_override.tf
```

Use `infra/envs/prod` for prod. To run validate only: `terraform init -backend=false && terraform validate`.

### GitHub Actions

`.github/workflows/terraform-plan.yml` runs on pull requests that change `infra/**`, for dev and prod: `fmt`, `init`, `validate`, `plan -refresh=false`. The plan is posted as a PR comment, uploaded as an artifact (`tfplan-dev`, `tfplan-prod`) and shown in the job summary.

## Local database

```bash
docker compose up -d
docker compose ps
```

On first start the migrations and seed data are loaded automatically. To reset:

```bash
docker compose down -v
docker compose up -d
```

Connection: `localhost:5432`, user `postgres`, password `postgres`, database `hotel_db` (override in `.env`).

### Check seed data

```bash
docker compose exec db psql -U postgres -d hotel_db -c "
SELECT count(*) AS bookings,
       count(DISTINCT city) AS cities,
       count(DISTINCT org_id) AS orgs,
       count(DISTINCT status) AS statuses
FROM hotel_bookings;"

docker compose exec db psql -U postgres -d hotel_db -c "
SELECT event_type, count(*) FROM booking_events GROUP BY event_type;"
```

Expected: 2000 bookings, 8 cities, 5 orgs, 4 statuses, ~3400 events.

## Index for the report query

```sql
CREATE INDEX idx_hotel_bookings_city_created_at
    ON hotel_bookings (city, created_at)
    INCLUDE (org_id, status, amount);
```

- `city` first because it is an equality filter, `created_at` second because it is a range filter.
- `org_id`, `status`, `amount` are in `INCLUDE`, so the query is answered from the index alone (Index Only Scan) without reading the table.
- `booking_events(booking_id)` is also indexed because postgres does not index foreign keys automatically.

Verify:

```bash
docker compose exec db psql -U postgres -d hotel_db -c "
EXPLAIN ANALYZE
SELECT org_id, status, COUNT(*), SUM(amount)
FROM hotel_bookings
WHERE city = 'delhi' AND created_at >= NOW() - INTERVAL '30 days'
GROUP BY org_id, status;"
```

Expected: `Index Only Scan using idx_hotel_bookings_city_created_at` with `Heap Fetches: 0`.

## Backup and restore

```bash
./scripts/backup.sh
./scripts/restore.sh
```

- `backup.sh` creates `backups/hotel_db_<YYYYmmdd_HHMMSS>.sql.gz`.
- `restore.sh` restores the latest backup (or a file passed as an argument) into a fresh database `hotel_db_restore`, then compares it with `hotel_db`.

```bash
./scripts/restore.sh backups/hotel_db_20261211_152824.sql.gz
```

### Verify the restore

The script prints both databases and ends with:

```
>> Restore OK: restored database matches the original.
```

Manual checks:

```bash
docker compose exec db psql -U postgres -l | grep hotel_db

for db in hotel_db hotel_db_restore; do
  echo "== $db"
  docker compose exec -T db psql -U postgres -d $db -At -c \
    "SELECT (SELECT count(*) FROM hotel_bookings) || ' bookings, ' ||
            (SELECT count(*) FROM booking_events) || ' events';"
done

for db in hotel_db hotel_db_restore; do
  docker compose exec -T db psql -U postgres -d $db -At -c "
    SELECT org_id, status, COUNT(*), SUM(amount) FROM hotel_bookings
    WHERE city = 'delhi' AND created_at >= NOW() - INTERVAL '30 days'
    GROUP BY org_id, status ORDER BY 1, 2;" > /tmp/report_$db.txt
done
diff /tmp/report_hotel_db.txt /tmp/report_hotel_db_restore.txt && echo "same data"

docker compose exec db psql -U postgres -d hotel_db_restore -c "\di"
```

## Notes

- Not applied to a real AWS account.
- The S3 state bucket `hotel-booking-terraform-state` is expected to exist before `terraform init`.
- If port 5432 is in use, set `POSTGRES_PORT=5433` in `.env`.
