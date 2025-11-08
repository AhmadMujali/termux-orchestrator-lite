 DEVOPS – TERMUX-ORCHESTRATOR-LITE

A Lightweight DevOps Orchestrator and Monitoring System for Termux and Linux
Author: Ahmad Mujali
Year: 2025

---

OVERVIEW

AI DevOps – Termux Monitor Ultra-Mini Matrix is a lightweight orchestrator system built with Bash and Node.js.
Its primary purpose is to bring observability, automation, and modular orchestration features
to portable environments such as Termux (Android) or minimal Linux systems, without requiring large infrastructure like Docker or Kubernetes.

The system provides real-time metrics visualization, performs automated health checks on external services,
handles self-recovery processes, and displays live logs using Server-Sent Events (SSE) from a Node.js backend.

---

MAIN FEATURES

1. Real-time system monitoring including CPU, Memory, Disk, Network, and uptime.
2. Automated health checks for external services such as Prometheus, Grafana, and Loki.
3. SSE integration with Node.js for real-time log streaming.
4. Automatic port fallback and recovery handling.
5. Degraded mode simulation when SSE connection fails.
6. Terminal-based dashboard with ASCII layout and sparkline charts.
7. Graceful shutdown with proper cleanup of all background processes.
8. Fully modular design allowing independent function and service expansion.

---

SYSTEM ARCHITECTURE

Core Components

start.sh (Bash)
│
├── get_metrics()               : Collects system metrics (CPU, RAM, Disk, IP, uptime)
├── check_external_service()    : Performs HTTP probes to Prometheus, Grafana, Loki
├── connect_sse()               : Establishes SSE connection with Node.js backend
├── start_server()              : Automatically runs Node.js server.js if available
├── update_*()                  : Updates terminal UI dynamically
└── cleanup()                   : Safely shuts down and terminates all background processes

server.js (Node.js)
│
├── Express HTTP Server
├── SSE endpoint /events/stream for real-time event streaming
├── Optional integrations: Redis, Proxy Middleware, Helmet, etc.

---

REQUIRED DEPENDENCIES

A. Bash Environment (Termux / Linux)
Install the following packages:

pkg install nodejs curl jq nc coreutils procps -y

For Debian or Ubuntu systems:
sudo apt install nodejs curl jq netcat coreutils procps -y

B. Node.js Dependencies
Run inside your project directory:

npm install express cors body-parser axios helmet

Optional packages if used in your server.js implementation:
npm install http-proxy-middleware redis pdfkit

---

DIRECTORY STRUCTURE

my_portfolio_termux/
│
├── start.sh          : Bash orchestrator script
├── server.js         : Node.js backend service
├── system.log        : Auto-generated runtime log file
└── package.json      : Node.js dependency manifest

---

USAGE INSTRUCTIONS

1. Ensure all dependencies are installed.
2. Navigate to your project directory.
3. Grant execute permission to start.sh
   chmod +x start.sh
4. Run the system
   bash start.sh

When executed, the script will:

* Start the Node.js backend server automatically.
* Connect to the SSE endpoint at /events/stream.
* Display the terminal dashboard with real-time data.
* Continuously update all metrics every two seconds.

---

TERMINAL OUTPUT PREVIEW

---

SYSTEM METRICS
CPU: 18% ███▁▁▁▁▁▁▁▁▁▁▁
MEM: 542/2048 ██████▁▁▁▁
DISK: 20%
NET I/O: 12kB/s IN / 8kB/s OUT
Port: 8000
----------

SERVICES STATUS
server-main   → ● OK
prometheus    → ● OK
grafana       → ● OK
loki          → ✖ FAIL (000)
----------------------------

LOGS SERVER (Last 5)
[12:05:33] Server running on port 8000
[12:05:35] Observer heartbeat active
[12:05:37] Grafana unreachable
------------------------------

Press Ctrl + C to safely exit and terminate all background processes.

---

SERVER.JS INTEGRATION

To enable Server-Sent Events (SSE) functionality, add the following code to your server.js file:

const express = require('express');
const cors = require('cors');
const app = express();
const PORT = process.env.PORT || 8000;

app.use(cors());
app.use(express.json());

// SSE endpoint for streaming logs and status updates
app.get('/events/stream', (req, res) => {
res.set({
'Content-Type': 'text/event-stream',
'Cache-Control': 'no-cache',
'Connection': 'keep-alive'
});

```
const send = (provider, level, msg) => {
    res.write(`data: ${JSON.stringify({ provider, level, msg })}\n\n`);
};

// Initial message
send('server-main', 'OK', 'Server running on port ' + PORT);

// Heartbeat every 3 seconds
const interval = setInterval(() => {
    send('observer', 'OK', 'Heartbeat: ' + new Date().toISOString());
}, 3000);

req.on('close', () => {
    clearInterval(interval);
});
```

});

// Start the server
app.listen(PORT, () => {
console.log('Server running at [http://127.0.0.1](http://127.0.0.1):' + PORT);
});

Once saved, running start.sh will automatically detect this SSE endpoint and display live data
directly on the terminal dashboard in real-time.

---

HOW IT WORKS

1. start.sh initializes environment variables and terminal configuration.
2. It checks whether server.js is active or not.
3. If not running, it starts Node.js automatically.
4. It then attempts to connect to the SSE endpoint /events/stream.
5. Upon successful connection, live log and metrics data are streamed directly to the dashboard.
6. If SSE connection fails, the system switches into degraded mode using simulated local data.
7. Metrics are refreshed at regular intervals (default 2 seconds).
8. On Ctrl + C, all processes are gracefully terminated and terminal state restored.

---

USAGE TIPS

* Use tail -f system.log to watch real-time logs from Bash and Node.js.
* Adjust REFRESH=2 to REFRESH=1 for faster UI updates.
* Enable shell debugging by adding set -x at the beginning of start.sh.
* Use landscape mode for optimal terminal layout display.
* Add a lock file to prevent multiple instances from running simultaneously.

Example:
[ -e /tmp/termux_monitor.lock ] && exit 1
echo $$ > /tmp/termux_monitor.lock
trap 'rm -f /tmp/termux_monitor.lock; exit 0' EXIT

---

SECURITY NOTES

* The script does not modify system files outside the project directory.
* All network requests are restricted to localhost (127.0.0.1).
* Dummy services such as observer, cron, and patrol run passively.
* Safe to execute in Termux or Linux environments without root privileges.

---

TAGS

DevOps
Automation
Termux
Bash Scripting
Node.js
Observability
Lightweight Systems
Open Source

---

This documentation file is ready for publication on GitHub or to serve as a professional internal README.
It follows modern DevOps documentation standards with a clear, structured, and readable layout for both engineers and recruiters.
