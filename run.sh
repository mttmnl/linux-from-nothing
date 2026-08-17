#!/usr/bin/env bash

echo "i suggest u install openbsd's netcat. ctrl-c to resume"
sudo apt install netcat-openbsd
set -ex

docker build -t image_id .
# https://www.dash0.com/faq/how-to-access-a-host-port-from-inside-a-docker-container
docker run --rm --privileged -p '5900:5900' --add-host=host.docker.internal:host-gateway --volume $(pwd)/src:/tmp --volume /lib/modules:/lib/modules:ro --volume /dev:/dev --volume /boot:/boot:ro image_id &
nc -l 5901
sleep 2
vncviewer 0.0.0.0:5900
