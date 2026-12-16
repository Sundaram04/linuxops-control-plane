# High CPU utilization

A bounded busy loop consumes one logical CPU. On a many-core guest the process is clear in the process table even when aggregate utilization remains low.

~~~bash
bash scripts/system/cpu-monitor.sh
timeout 20s bash -c 'while :; do :; done' &
load_pid=$!
bash scripts/system/cpu-monitor.sh 1 95 2
bash scripts/system/process-monitor.sh 10
ps -o pid,ppid,pcpu,comm --ppid "$load_pid"
kill -TERM "$load_pid" 2>/dev/null || true
wait "$load_pid" || true
bash scripts/system/cpu-monitor.sh
~~~

Record the baseline, CPU sample, and busiest process. Correlate the loop with the timeout process using the parent PID. The wrapper exits after 20 seconds and bounds accidental load. Confirm its child has gone and compare the following CPU sample with baseline. Set alert thresholds from measured load and require sustained high usage before intervention.
