# 2026-12-03 01:45:41 by RouterOS 7.23.7
# system id = mi/SrKE4NDM
#
/interface ethernet
set [ find default-name=ether1 ] disable-running-check=no
set [ find default-name=ether2 ] disable-running-check=no
set [ find default-name=ether3 ] disable-running-check=no
set [ find default-name=ether4 ] disable-running-check=no
set [ find default-name=ether5 ] disable-running-check=no
set [ find default-name=ether6 ] disable-running-check=no
/interface vlan
add interface=ether2 name=VLAN30-USERS vlan-id=30
add interface=ether2 name=VLAN40-USERS vlan-id=40
/ip ipsec profile
add dh-group=modp2048 dpd-interval=10s enc-algorithm=des hash-algorithm=sha256 lifetime=8h name=M1-IKE2
/ip ipsec peer
add address=198.51.100.98/32 exchange-mode=ike2 local-address=203.0.113.98 name=M1-FGT profile=M1-IKE2
/ip ipsec proposal
add auth-algorithms=sha256 enc-algorithms=des lifetime=1h name=M1-ESP pfs-group=none
/ip pool
add name=POOL-VLAN30 ranges=10.24.96.10-10.24.96.120
add name=POOL-VLAN40 ranges=10.24.97.10-10.24.97.120
/ip dhcp-server
add address-pool=POOL-VLAN30 interface=VLAN30-USERS lease-time=1h name=DHCP-VLAN30
add address-pool=POOL-VLAN40 interface=VLAN40-USERS lease-time=1h name=DHCP-VLAN40
/ip address
add address=10.24.96.1/25 comment="GATEWAY VLAN30" interface=VLAN30-USERS network=10.24.96.0
add address=10.24.97.1/25 comment="GATEWAY VLAN40" interface=VLAN40-USERS network=10.24.97.0
add address=203.0.113.98/30 comment="M1 WAN ISP" interface=ether1 network=203.0.113.96
/ip dhcp-server network
add address=10.24.96.0/25 dns-server=8.8.8.8,1.1.1.1 gateway=10.24.96.1
add address=10.24.97.0/25 dns-server=8.8.8.8,1.1.1.1 gateway=10.24.97.1
/ip dns
set allow-remote-requests=yes servers=8.8.8.8,1.1.1.1
/ip firewall filter
add action=drop chain=forward comment="M1 BLOQUEO VLAN40 A SERVIDORES" dst-address=10.24.96.128/28 in-interface=\
    VLAN40-USERS log=yes log-prefix="M1-V40-DENY "
add action=drop chain=forward comment="M1 BLOQUEO TRAFICO SIN IPSEC" dst-address=10.24.96.128/28 ipsec-policy=out,none \
    src-address=10.24.96.0/25
/ip firewall nat
add action=accept chain=srcnat comment="M1 EXENCION NAT VPN" dst-address=10.24.96.128/28 src-address=10.24.96.0/25
add action=masquerade chain=srcnat comment="M1 INTERNET VLAN30" out-interface=ether1 src-address=10.24.96.0/25
add action=masquerade chain=srcnat comment="M1 INTERNET VLAN40" out-interface=ether1 src-address=10.24.97.0/25
/ip ipsec identity
add peer=M1-FGT
/ip ipsec policy
add comment="M1 VPN VLAN30" dst-address=10.24.96.128/28 peer=M1-FGT proposal=M1-ESP src-address=10.24.96.0/25 tunnel=\
    yes
/ip route
add dst-address=0.0.0.0/0 gateway=203.0.113.97
/system identity
set name=R-SUC-20240963
