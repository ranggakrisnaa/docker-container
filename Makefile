.PHONY: help up down restart logs clean reset ps health

help: ## Show this help message
	@echo 'Usage: make [target]'
	@echo ''
	@echo 'Available targets:'
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "  %-15s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

up: ## Start all infrastructure services
	docker-compose up -d

down: ## Stop all services
	docker-compose down

restart: ## Restart all services
	docker-compose restart

logs: ## Show logs for all services
	docker-compose logs -f

ps: ## Show running containers
	docker-compose ps

health: ## Check health status of all services
	@echo "Checking service health..."
	@docker-compose ps

clean: ## Remove all containers and volumes
	docker-compose down -v
	docker system prune -f

reset: clean up ## Reset and restart all services

# Individual service commands
up-postgres-primary: ## Start PostgreSQL primary
	docker-compose up -d postgres-primary

up-postgres-replica: ## Start PostgreSQL replica
	docker-compose up -d postgres-replica

up-postgres: ## Start PostgreSQL (primary and replica)
	docker-compose up -d postgres-primary postgres-replica

up-redis: ## Start only Redis
	docker-compose up -d redis

up-rabbitmq: ## Start only RabbitMQ
	docker-compose up -d rabbitmq

up-mongodb: ## Start only MongoDB
	docker-compose up -d mongodb

up-kafka: ## Start Kafka and Zookeeper
	docker-compose up -d zookeeper kafka

up-elasticsearch: ## Start Elasticsearch
	docker-compose up -d elasticsearch

# Shell access
shell-postgres-primary: ## Open PostgreSQL primary shell
	docker exec -it shared-postgres-primary psql -U postgres

shell-postgres-replica: ## Open PostgreSQL replica shell
	docker exec -it shared-postgres-replica psql -U postgres

shell-redis: ## Open Redis CLI
	docker exec -it shared-redis redis-cli -a redis123

shell-mongo: ## Open MongoDB shell
	docker exec -it shared-mongodb mongosh -u mongo -p mongo123

shell-kafka: ## Open Kafka shell
	docker exec -it shared-kafka bash

shell-elasticsearch: ## Open Elasticsearch shell
	docker exec -it shared-elasticsearch bash

# Testing
test-postgres-primary: ## Test PostgreSQL primary connection
	docker exec -it shared-postgres-primary psql -U postgres -c "SELECT version();"

test-postgres-replica: ## Test PostgreSQL replica connection
	docker exec -it shared-postgres-replica psql -U postgres -c "SELECT version();"

test-postgres-replication: ## Test PostgreSQL replication status
	@echo "Primary server status:"
	docker exec -it shared-postgres-primary psql -U postgres -c "SELECT * FROM pg_stat_replication;"
	@echo "\nReplica server status:"
	docker exec -it shared-postgres-replica psql -U postgres -c "SELECT pg_is_in_recovery();"

test-redis: ## Test Redis connection
	docker exec -it shared-redis redis-cli -a redis123 ping

test-rabbitmq: ## Test RabbitMQ status
	docker exec -it shared-rabbitmq rabbitmq-diagnostics status

test-mongodb: ## Test MongoDB connection
	docker exec -it shared-mongodb mongosh -u mongo -p mongo123 --eval "db.version()"

test-kafka: ## Test Kafka connection
	docker exec -it shared-kafka kafka-topics --bootstrap-server localhost:9092 --list

test-elasticsearch: ## Test Elasticsearch connection
	curl -X GET "localhost:9200/_cluster/health?pretty"

test-all: ## Test all services
	@echo "=== Testing PostgreSQL Primary ==="
	@make test-postgres-primary
	@echo "\n=== Testing PostgreSQL Replica ==="
	@make test-postgres-replica
	@echo "\n=== Testing PostgreSQL Replication ==="
	@make test-postgres-replication
	@echo "\n=== Testing Redis ==="
	@make test-redis
	@echo "\n=== Testing RabbitMQ ==="
	@make test-rabbitmq
	@echo "\n=== Testing MongoDB ==="
	@make test-mongodb
	@echo "\n=== Testing Kafka ==="
	@make test-kafka
	@echo "\n=== Testing Elasticsearch ==="
	@make test-elasticsearch

# Kafka operations
kafka-create-topic: ## Create a test Kafka topic
	docker exec -it shared-kafka kafka-topics --create --bootstrap-server localhost:9092 --topic test-topic --partitions 3 --replication-factor 1

kafka-list-topics: ## List all Kafka topics
	docker exec -it shared-kafka kafka-topics --bootstrap-server localhost:9092 --list

kafka-describe-topic: ## Describe a Kafka topic (usage: make kafka-describe-topic TOPIC=test-topic)
	docker exec -it shared-kafka kafka-topics --bootstrap-server localhost:9092 --describe --topic $(TOPIC)

# Elasticsearch operations
es-create-index: ## Create a test Elasticsearch index
	curl -X PUT "localhost:9200/test-index?pretty" -H 'Content-Type: application/json' -d'{"settings": {"number_of_shards": 1, "number_of_replicas": 0}}'

es-list-indices: ## List all Elasticsearch indices
	curl -X GET "localhost:9200/_cat/indices?v"

es-cluster-health: ## Check Elasticsearch cluster health
	curl -X GET "localhost:9200/_cluster/health?pretty"

# Backup operations
backup-postgres-primary: ## Backup PostgreSQL primary database
	docker exec -t shared-postgres-primary pg_dumpall -U postgres > backup-postgres-primary-$$(date +%Y%m%d-%H%M%S).sql

backup-mongodb: ## Backup MongoDB database
	docker exec -t shared-mongodb mongodump --username mongo --password mongo123 --authenticationDatabase admin --out=/tmp/backup
	docker cp shared-mongodb:/tmp/backup ./backup-mongodb-$$(date +%Y%m%d-%H%M%S)

# Setup
init: ## Initialize project structure
	mkdir -p config init-scripts/postgres init-scripts/mongodb
	chmod +x init-scripts/postgres/*.sh || true

# Monitoring
logs-postgres-primary: ## Show PostgreSQL primary logs
	docker-compose logs -f postgres-primary

logs-postgres-replica: ## Show PostgreSQL replica logs
	docker-compose logs -f postgres-replica

logs-kafka: ## Show Kafka logs
	docker-compose logs -f kafka

logs-elasticsearch: ## Show Elasticsearch logs
	docker-compose logs -f elasticsearch