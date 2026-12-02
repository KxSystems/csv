t:use`kx.test;

t.feature `kx.csv.network;
t.before[{net:: use`kx.csv.network}];
t.assertMatch[{net.toGuid6"2001:db8::1"};"G"$"20010db8-0000-0000-0000-000000000001";([name:"IPv6 address as a GUID"])];
t.assertMatch[{(net.isIPv6("::1";"fe80::1");net.isIPv6("::1";enlist"x"))};10b;([name:"a list of IPv6 addresses, all of which must be valid"])];
t.assertMatch[{net.toGuid6 each("::ffff:192.0.2.128";"::ffff:c000:280";"1.2.3.4";"::ffff:192.0.2.256";"::ffff:1.2.3.4.5";"::1.2.3";"::ffff:192.0.2.1a")};((enlist"G"$"00000000-0000-0000-0000-ffffc0000280"),(enlist"G"$"00000000-0000-0000-0000-ffffc0000280"),5#0Ng);([name:"IPv4 embedded in the last 32 bits"])];
t.assertError[{net.isIPv6`a`b};"type";([name:"typed: a list of strings is expected, not symbols"])];
t.assertMatch[{net.isIPv6()};1b;([name:"typed: an empty list of strings is accepted"])]
