#!/bin/bash
# Starts the Schema Registry of Confluent for checks, without TLS and without a password.
#
# The container shares the network of the broker. When the registry is killed, it starts
# again, and finds its schemas in Kafka.

export SCHEMA_REGISTRY_HOST_NAME=localhost SCHEMA_REGISTRY_LISTENERS=http://0.0.0.0:8081
export SCHEMA_REGISTRY_KAFKASTORE_BOOTSTRAP_SERVERS=localhost:9092

while true; do
  /etc/confluent/docker/run &
  echo $! > /tmp/registry.pid
  wait $!
done
