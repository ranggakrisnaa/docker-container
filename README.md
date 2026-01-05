# Docker Container Infrastructure

Infrastruktur Docker Compose yang lengkap dengan PostgreSQL (Primary-Replica), Redis, RabbitMQ, MongoDB, Kafka, dan Elasticsearch.

## Services

### 1. PostgreSQL (Primary-Replica Setup)

- **Primary**: Port 5432
- **Replica**: Port 5433
- User: `postgres`
- Password: `postgres`
- Replication User: `replicator`
- Replication Password: `replicator123`
- Fitur: Streaming replication, hot standby

### 2. Redis Cache

- Port: 6379
- Max Memory: 256MB
- Policy: noeviction
- Mode: In-memory only (no persistence)

### 3. RabbitMQ Message Broker

- AMQP Port: 5672
- Management UI: http://localhost:15672
- User: `rabbitmq`
- Password: `rabbitmq123`

### 4. MongoDB NoSQL Database

- Port: 27017
- User: `mongo`
- Password: `mongo123`
- Storage Engine: WiredTiger
- Cache Size: 512MB

### 5. Apache Kafka & Zookeeper

- **Zookeeper**: Port 2181
- **Kafka**: Port 9092 (internal), 29092 (host)
- Auto create topics: enabled
- Default partitions: 3
- Retention: 168 hours (7 days)

### 6. Elasticsearch

- HTTP Port: 9200
- Transport Port: 9300
- Cluster: single-node
- Security: disabled (development)
- Heap Size: 512MB

## Quick Start

### Start All Services

```bash
make up
```

### Check Service Status

```bash
make ps
make health
```

### View Logs

```bash
make logs                    # All services
make logs-postgres-primary   # PostgreSQL primary only
make logs-kafka             # Kafka only
make logs-elasticsearch     # Elasticsearch only
```

### Test All Services

```bash
make test-all
```

## PostgreSQL Replication

### Check Replication Status

**Primary Server:**

```bash
make test-postgres-replication
# atau
docker exec -it shared-postgres-primary psql -U postgres -c "SELECT * FROM pg_stat_replication;"
```

**Replica Server:**

```bash
docker exec -it shared-postgres-replica psql -U postgres -c "SELECT pg_is_in_recovery();"
```

### Connection Strings

**Primary (Read/Write):**

```
postgresql://postgres:postgres@localhost:5432/postgres
```

**Replica (Read Only):**

```
postgresql://postgres:postgres@localhost:5433/postgres
```

## Kafka Operations

### Create Topic

```bash
make kafka-create-topic
# atau dengan nama custom:
docker exec -it shared-kafka kafka-topics --create --bootstrap-server localhost:9092 --topic my-topic --partitions 3 --replication-factor 1
```

### List Topics

```bash
make kafka-list-topics
```

### Describe Topic

```bash
make kafka-describe-topic TOPIC=test-topic
```

### Produce Messages

```bash
docker exec -it shared-kafka kafka-console-producer --bootstrap-server localhost:9092 --topic test-topic
```

### Consume Messages

```bash
docker exec -it shared-kafka kafka-console-consumer --bootstrap-server localhost:9092 --topic test-topic --from-beginning
```

## Elasticsearch Operations

### Check Cluster Health

```bash
make es-cluster-health
# atau
curl -X GET "localhost:9200/_cluster/health?pretty"
```

### Create Index

```bash
make es-create-index
# atau
curl -X PUT "localhost:9200/my-index?pretty" -H 'Content-Type: application/json' -d'
{
  "settings": {
    "number_of_shards": 1,
    "number_of_replicas": 0
  }
}'
```

### List Indices

```bash
make es-list-indices
# atau
curl -X GET "localhost:9200/_cat/indices?v"
```

### Index Document

```bash
curl -X POST "localhost:9200/my-index/_doc?pretty" -H 'Content-Type: application/json' -d'
{
  "title": "Sample Document",
  "content": "This is a test document"
}'
```

### Search Documents

```bash
curl -X GET "localhost:9200/my-index/_search?pretty" -H 'Content-Type: application/json' -d'
{
  "query": {
    "match_all": {}
  }
}'
```

## Individual Service Commands

### Start Individual Services

```bash
make up-postgres              # PostgreSQL (primary + replica)
make up-postgres-primary      # PostgreSQL primary only
make up-postgres-replica      # PostgreSQL replica only
make up-redis                 # Redis
make up-rabbitmq             # RabbitMQ
make up-mongodb              # MongoDB
make up-kafka                # Kafka + Zookeeper
make up-elasticsearch        # Elasticsearch
```

### Shell Access

```bash
make shell-postgres-primary   # PostgreSQL primary shell
make shell-postgres-replica   # PostgreSQL replica shell
make shell-redis             # Redis CLI
make shell-mongo             # MongoDB shell
make shell-kafka             # Kafka shell
make shell-elasticsearch     # Elasticsearch shell
```

### Individual Service Tests

```bash
make test-postgres-primary
make test-postgres-replica
make test-redis
make test-rabbitmq
make test-mongodb
make test-kafka
make test-elasticsearch
```

## Backup Operations

### PostgreSQL Primary Backup

```bash
make backup-postgres-primary
```

### MongoDB Backup

```bash
make backup-mongodb
```

## Management Interfaces

- **RabbitMQ Management**: http://localhost:15672

  - Username: `rabbitmq`
  - Password: `rabbitmq123`

- **Elasticsearch**: http://localhost:9200

## Network Configuration

All services are connected to `shared-network` (172.20.0.0/16):

- PostgreSQL Primary: 172.20.0.2
- Redis: 172.20.0.3
- RabbitMQ: 172.20.0.4
- MongoDB: 172.20.0.5
- Zookeeper: 172.20.0.6
- PostgreSQL Replica: 172.20.0.7
- Kafka: 172.20.0.8
- Elasticsearch: 172.20.0.9

## Resource Limits

| Service            | Memory Limit | CPU Limit | Memory Reserved |
| ------------------ | ------------ | --------- | --------------- |
| PostgreSQL Primary | 512MB        | 0.5       | 256MB           |
| PostgreSQL Replica | 512MB        | 0.5       | 256MB           |
| Redis              | 384MB        | 0.3       | 256MB           |
| RabbitMQ           | 768MB        | 0.5       | 384MB           |
| MongoDB            | 1GB          | 0.5       | 512MB           |
| Zookeeper          | 512MB        | 0.5       | 256MB           |
| Kafka              | 1GB          | 0.7       | 512MB           |
| Elasticsearch      | 1GB          | 0.7       | 512MB           |

**Total**: ~5GB RAM, ~4.0 CPUs

## Data Persistence

All data is persisted in Docker volumes:

- `postgres_primary_data`
- `postgres_replica_data`
- `redis_data`
- `rabbitmq_data`
- `mongodb_data`
- `kafka_data`
- `zookeeper_data`
- `zookeeper_logs`
- `elasticsearch_data`

## Cleanup

### Stop All Services

```bash
make down
```

### Remove All Data (Caution!)

```bash
make clean
```

### Reset Everything

```bash
make reset
```

## Troubleshooting

### PostgreSQL Replica Not Connecting

1. Check primary is running:

```bash
docker-compose ps postgres-primary
```

2. Check replication user exists:

```bash
docker exec -it shared-postgres-primary psql -U postgres -c "SELECT rolname FROM pg_roles WHERE rolname='replicator';"
```

3. Restart replica:

```bash
docker-compose restart postgres-replica
```

### Kafka Connection Issues

1. Check Zookeeper is healthy:

```bash
docker exec -it shared-zookeeper nc -z localhost 2181
```

2. Check Kafka logs:

```bash
make logs-kafka
```

### Elasticsearch Yellow/Red Status

1. Check cluster health:

```bash
curl -X GET "localhost:9200/_cluster/health?pretty"
```

2. Reduce replica count (single-node setup):

```bash
curl -X PUT "localhost:9200/_settings?pretty" -H 'Content-Type: application/json' -d'
{
  "index": {
    "number_of_replicas": 0
  }
}'
```

## Best Practices

1. **PostgreSQL Replication**: Gunakan primary untuk write operations, replica untuk read operations
2. **Kafka Topics**: Sesuaikan jumlah partisi dengan kebutuhan throughput
3. **Elasticsearch**: Monitor disk usage dan heap memory
4. **Resource Monitoring**: Gunakan `docker stats` untuk monitoring real-time
5. **Backup**: Jalankan backup secara berkala untuk data penting
6. **Security**: Ganti password default untuk production environment

## Development vs Production

**Development (Current)**:

- Single-node setup
- No SSL/TLS
- Default passwords
- Resource limits untuk development

**Production Recommendations**:

- Multi-node clusters
- Enable SSL/TLS
- Strong passwords dan secrets management
- Increase resource limits
- Enable monitoring (Prometheus, Grafana)
- Setup proper logging
- Implement backup strategies
- Network isolation
