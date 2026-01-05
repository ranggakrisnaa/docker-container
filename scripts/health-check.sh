#!/bin/bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== Docker Infrastructure Health Check ===${NC}\n"

# Function to check service health
check_service() {
    local service_name=$1
    local container_name=$2
    local check_command=$3
    
    echo -n "Checking ${service_name}... "
    
    if docker ps --format '{{.Names}}' | grep -q "^${container_name}$"; then
        if eval "$check_command" > /dev/null 2>&1; then
            echo -e "${GREEN}✓ Healthy${NC}"
            return 0
        else
            echo -e "${YELLOW}⚠ Running but unhealthy${NC}"
            return 1
        fi
    else
        echo -e "${RED}✗ Not running${NC}"
        return 2
    fi
}

# Check each service
check_service "PostgreSQL Primary" "shared-postgres-primary" \
    "docker exec shared-postgres-primary pg_isready -U postgres"

check_service "PostgreSQL Replica" "shared-postgres-replica" \
    "docker exec shared-postgres-replica pg_isready -U postgres"

check_service "Redis" "shared-redis" \
    "docker exec shared-redis redis-cli -a redis123 ping"

check_service "RabbitMQ" "shared-rabbitmq" \
    "docker exec shared-rabbitmq rabbitmq-diagnostics -q ping"

check_service "MongoDB" "shared-mongodb" \
    "docker exec shared-mongodb mongosh --quiet --eval 'db.adminCommand(\"ping\")' -u mongo -p mongo123"

check_service "Zookeeper" "shared-zookeeper" \
    "docker exec shared-zookeeper nc -z localhost 2181"

check_service "Kafka" "shared-kafka" \
    "docker exec shared-kafka kafka-broker-api-versions --bootstrap-server localhost:9092"

check_service "Elasticsearch" "shared-elasticsearch" \
    "curl -sf http://localhost:9200/_cluster/health"

echo -e "\n${BLUE}=== PostgreSQL Replication Status ===${NC}"
echo -n "Checking replication... "
if docker exec shared-postgres-primary psql -U postgres -t -c "SELECT count(*) FROM pg_stat_replication;" 2>/dev/null | grep -q "1"; then
    echo -e "${GREEN}✓ Active${NC}"
    docker exec shared-postgres-primary psql -U postgres -c "SELECT application_name, state, sync_state FROM pg_stat_replication;" 2>/dev/null
else
    echo -e "${YELLOW}⚠ No active replication${NC}"
fi

echo -e "\n${BLUE}=== Resource Usage ===${NC}"
docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.MemPerc}}" | grep "shared-"

echo -e "\n${BLUE}=== Service URLs ===${NC}"
echo "PostgreSQL Primary:  postgresql://postgres:postgres@localhost:5432/postgres"
echo "PostgreSQL Replica:  postgresql://postgres:postgres@localhost:5433/postgres"
echo "Redis:              redis://localhost:6379"
echo "RabbitMQ Management: http://localhost:15672 (rabbitmq/rabbitmq123)"
echo "MongoDB:            mongodb://mongo:mongo123@localhost:27017"
echo "Kafka:              localhost:9092"
echo "Elasticsearch:      http://localhost:9200"

echo -e "\n${GREEN}Health check completed!${NC}"
