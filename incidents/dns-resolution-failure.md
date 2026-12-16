# DNS negative lookup

A reserved .invalid name produces a controlled negative lookup without changing network or resolver configuration.

~~~bash
dig +time=2 +tries=1 example.com
dig +time=2 +tries=1 linuxops-drill.invalid
getent ahosts linuxops-drill.invalid
bash tests/test-network-connectivity.sh --dns linuxops-drill.invalid
ip route show default
bash tests/test-network-connectivity.sh --dns example.com
~~~

Record the DNS status and connectivity-test exit code. NXDOMAIN indicates a DNS answer that the name does not exist. A resolver timeout indicates a different failure. The route and known-good lookup help narrow the cause to the test name. Verify the ordinary lookup still works. For real incidents monitor both resolver response codes and latency.
