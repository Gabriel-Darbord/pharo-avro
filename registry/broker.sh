#!/bin/bash
# Starts one broker of Apache Kafka for checks, in the image apache/kafka.
#
# It tells its clients the port of the host, which must be known before it starts:
# the script waits for the file /tmp/port. The containers that share the network of
# this one reach the broker at localhost:9092.
set -e

echo "Waiting for the port"
until [ -s /tmp/port ]; do sleep 0.1; done

export KAFKA_NODE_ID=1 KAFKA_PROCESS_ROLES=broker,controller KAFKA_CONTROLLER_QUORUM_VOTERS=1@localhost:9093
export KAFKA_LISTENERS=INSIDE://:9092,CONTROLLER://:9093,CLIENT://:19092
export KAFKA_ADVERTISED_LISTENERS=INSIDE://localhost:9092,CLIENT://$(cat /tmp/port)
export KAFKA_LISTENER_SECURITY_PROTOCOL_MAP=INSIDE:PLAINTEXT,CONTROLLER:PLAINTEXT,CLIENT:PLAINTEXT
export KAFKA_CONTROLLER_LISTENER_NAMES=CONTROLLER KAFKA_INTER_BROKER_LISTENER_NAME=INSIDE
export KAFKA_OFFSETS_TOPIC_REPLICATION_FACTOR=1 KAFKA_OFFSETS_TOPIC_NUM_PARTITIONS=5
export KAFKA_TRANSACTION_STATE_LOG_REPLICATION_FACTOR=1 KAFKA_TRANSACTION_STATE_LOG_MIN_ISR=1
exec /etc/kafka/docker/run
