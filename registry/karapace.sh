#!/bin/bash
# Starts Karapace for checks: with TLS, and with a user and a password.
#
# The certificate is made here, for this container only, and its authority is in
# /tmp/ca.pem. The user is "ana" with the password "s3=cret".
#
# The container shares the network of the broker. When the registry is killed, it starts
# again, and finds its schemas in Kafka.
set -e
cd /tmp

# Python asks for these extensions, so they are written even where OpenSSL has them by default.
openssl req -x509 -newkey rsa:2048 -nodes -days 30 -subj "/CN=ca" \
  -addext "keyUsage=critical,keyCertSign,cRLSign" -keyout ca.key -out ca.pem 2> /dev/null
openssl req -newkey rsa:2048 -nodes -subj "/CN=registry" -keyout server.key -out server.request 2> /dev/null
printf "%s\n" "subjectAltName=DNS:localhost,IP:127.0.0.1" "authorityKeyIdentifier=keyid" \
  "keyUsage=critical,digitalSignature,keyEncipherment" "extendedKeyUsage=serverAuth" > extensions
openssl x509 -req -in server.request -CA ca.pem -CAkey ca.key -CAcreateserial -days 30 \
  -extfile extensions -out server.pem 2> /dev/null

cat > users.json <<END
{
  "users": [$(karapace_mkpasswd -u ana 's3=cret')],
  "permissions": [
    {"username": "ana", "operation": "Write", "resource": "Subject:.*"},
    {"username": "ana", "operation": "Write", "resource": "Config:"}
  ]
}
END

export KARAPACE_KARAPACE_REGISTRY=true KARAPACE_BOOTSTRAP_URI=localhost:9092 KARAPACE_TOPIC_NAME=_karapace
export KARAPACE_HOST=0.0.0.0 KARAPACE_PORT=8082 KARAPACE_ADVERTISED_HOSTNAME=localhost KARAPACE_ADVERTISED_PROTOCOL=https
export KARAPACE_CLUSTER_ID=karapace KARAPACE_GROUP_ID=karapace KARAPACE_MASTER_ELIGIBILITY=true KARAPACE_LOG_LEVEL=WARNING
export KARAPACE_SERVER_TLS_CERTFILE=/tmp/server.pem KARAPACE_SERVER_TLS_KEYFILE=/tmp/server.key
export KARAPACE_REGISTRY_AUTHFILE=/tmp/users.json

while true; do
  python3 -m karapace &
  echo $! > /tmp/registry.pid
  wait $! || true
done
