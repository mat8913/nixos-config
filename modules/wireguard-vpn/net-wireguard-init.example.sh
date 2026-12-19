#!/bin/sh

# chmod 700 /etc/wireguard-vpn/

ip -n physical link add wg0 type wireguard
ip -n physical link set dev wg0 netns 1 up

ip addr add dev wg0 ADDR4/32
ip addr add dev wg0 ADDR6/128
ip -4 route add default dev wg0
ip -6 route add default dev wg0

wg setconf wg0 /etc/wireguard-vpn/wg0.conf
