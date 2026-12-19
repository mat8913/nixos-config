#!/bin/sh

until ip -n physical link show eth0; do
  sleep 1
done

ip -n physical link set dev eth0 up
ip -n physical addr add ADDR/PREFIX dev eth0
ip -n physical route add default via ADDR dev eth0
