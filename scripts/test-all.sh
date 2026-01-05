make up#!/bin/bash

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}=== Testing All Services ===${NC}\n"

# PostgreSQL Primary
echo -e "${BLUE}1. Testing PostgreSQL Primary...${NC}"
docker exec shared-postgres-primary psql -U postgres -c "SELECT version();" && \
    echo -e "${GREEN}✓ PostgreSQL Primary: OK${NC}\n" || \
    echo -e "${RED}✗ PostgreSQL Primary: FAILED${NC}\n"

# PostgreSQL Replica
echo -e "${BLUE}2. Testing PostgreSQL Replica...${NC}"
docker exec shared-postgres-replica psql -U postgres -c "SELECT version();" && \
    echo -e "${GREEN}✓ PostgreSQL Replica: OK${NC}\n" || \
    echo -e "${RED}✗ PostgreSQL Replica: FAILED${NC}\n"

# PostgreSQL Replication Status
echo -e "${BLUE}3. Testing PostgreSQL Replication...${NC}"
echo "Primary replication status:"
docker exec shared-postgres-primary psql -U postgres -c "SELECT * FROM pg_stat_replication;"
echo -e "\nReplica recovery status:"
docker exec shared-postgres-replica psql -U postgres -c "SELECT pg_is_in_recovery();"
echo ""

# Redis
echo -e "${BLUE}4. Testing Redis...${NC}"
docker exec shared-redis redis-cli -a redis123 ping && \
    echo -e "${GREEN}✓ Redis: OK${NC}\n" || \
    echo -e "${RED}✗ Redis: FAILED${NC}\n"

# RabbitMQ
echo -e "${BLUE}5. Testing RabbitMQ...${NC}"
docker exec shared-rabbitmq rabbitmq-diagnostics status | head -n 10 && \
    echo -e "${GREEN}✓ RabbitMQ: OK${NC}\n" || \
    echo -e "${RED}✗ RabbitMQ: FAILED${NC}\n"

# MongoDB
echo -e "${BLUE}6. Testing MongoDB...${NC}"
docker exec shared-mongodb mongosh -u mongo -p mongo123 --quiet --eval "db.version()" && \
    echo -e "${GREEN}✓ MongoDB: OK${NC}\n" || \
    echo -e "${RED}✗ MongoDB: FAILED${NC}\n"

# Kafka
echo -e "${BLUE}7. Testing Kafka...${NC}"
docker exec shared-kafka kafka-topics --bootstrap-server localhost:9092 --list && \
    echo -e "${GREEN}✓ Kafka: OK${NC}\n" || \
    echo -e "${RED}✗ Kafka: FAILED${NC}\n"

# Elasticsearch
echo -e "${BLUE}8. Testing Elasticsearch...${NC}"
curl -s -X GET "localhost:9200/_cluster/health?pretty" && \
    echo -e "${GREEN}✓ Elasticsearch: OK${NC}\n" || \
    echo -e "${RED}✗ Elasticsearch: FAILED${NC}\n"

echo -e "${BLUE}=== All Tests Completed ===${NC}"
