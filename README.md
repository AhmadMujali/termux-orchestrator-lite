# 🧠 AI DEVOPS – TERMUX ORCHESTRATOR LITE

Author: Ahmad Mujali
Year: 2025

🔍 OVERVIEW

 AI DevOps – Termux-Orchestrator- Lite** is a lightweight, single-file orchestration and monitoring system built purely with **Bash** and optionally **Node.js** for SSE (Server-Sent Events) streaming.

It brings observability, automation, and real-time monitoring features to minimal environments such as **Termux (Android) or lightweight Linux systems — without requiring heavy infrastructure like Docker or Kubernetes.

The entire system is managed from a single script, `start.sh`, which handles system metrics collection, live dashboard updates, health checks, SSE connections, and safe process cleanup — all in one portable file.

---

 ⚙️ MAIN FEATURES

1. **Single-file Orchestrator** — everything runs inside one `start.sh` script.
2. Real-time Metrics — live CPU, Memory, Disk, Network, and uptime visualization.
3. Automated Service Health Checks - checks Prometheus, Grafana, Loki, and others.
4. Optional Node.js SSE Integration** — real-time event streaming from `server.js`.
5. Self-recovery Mode — switches to degraded mode when SSE connection fails.
6. ASCII Terminal Dashboard — minimalist sparkline-style real-time display.
7. Auto Port Fallback — automatically finds a new port if the current one is occupied.
8. Graceful Exit — safely terminates all background processes on shutdown.

---

 🧱 SYSTEM ARCHITECTURE

 📄 `start.sh` — Core Orchestrator (Single Bash Script)

All system logic resides within one file:

```
start.sh
├── get_metrics()            → Collects system data (CPU, RAM, Disk, IP, uptime)
├── check_external_service() → Performs HTTP checks to Prometheus, Grafana, Loki
├── connect_sse()            → Connects to Node.js backend if available
├── start_server()           → Automatically launches server.js if found
├── update_system_metrics()  → Refreshes metrics in the terminal
├── update_services_status() → Displays external service statuses
├── update_logs()            → Shows real-time logs or dummy fallback
├── cleanup()                → Gracefully terminates all background tasks
└── main_loop()              → Main execution cycle (default refresh: 2s)
```

 🌐 `server.js` — Optional SSE Backend (Node.js)

An optional backend providing real-time log and event streaming via SSE.

```
server.js
├── Express HTTP Server
├── /events/stream endpoint for Server-Sent Events
└── Optional integrations: Redis, Proxy, Helmet, etc.
```

---

 🧩 DEPENDENCIES

 A. Bash Environment (Termux / Linux)

```bash
pkg install nodejs curl jq nc coreutils procps -y
```

For Debian or Ubuntu:

```bash
sudo apt install nodejs curl jq netcat coreutils procps -y
```

 B. Node.js Dependencies (Optional)

```bash
npm install express cors body-parser axios helmet
```

Optional extras (if used in `server.js`):

```bash
npm install http-proxy-middleware redis pdfkit
```

---

 📁 DIRECTORY STRUCTURE

```
ai-devops-termux/
│
├── start.sh          ← Single-file Bash orchestrator
├── server.js         ← (Optional) Node.js SSE backend
├── system.log        ← Auto-generated runtime log
└── package.json      ← Optional Node.js manifest
```

---

 🚀 USAGE

1. Ensure all dependencies are installed.
2. Navigate to your project directory.
3. Grant execute permission:

   ```bash
   chmod +x start.sh
   ```
4. Run the system:

   ```bash
   bash start.sh
   ```

When executed:

* The script auto-starts `server.js` if present.
* Connects to `/events/stream` for live updates.
* Displays a real-time terminal dashboard.
* Refreshes data approximately every 2 seconds.

---

## 💻 TERMINAL DASHBOARD PREVIEW

```
SYSTEM METRICS
CPU: 18% ███▁▁▁▁▁▁▁▁▁▁▁
MEM: 542/2048 ██████▁▁▁▁
DISK: 20%
NET I/O: 12kB/s IN / 8kB/s OUT
PORT: 8000
----------

SERVICES STATUS
server-main   → ● OK
prometheus    → ● OK
grafana       → ● OK
loki          → ✖ FAIL (000)
----------------------------

LOG STREAM
[12:05:33] Server running on port 8000
[12:05:35] Observer heartbeat active
[12:05:37] Grafana unreachable
----------------------------

(Press Ctrl + C to safely terminate all processes)
```

---

 🧠 HOW IT WORKS

1. `start.sh` initializes environment variables and terminal UI.
2. Checks if `server.js` is running; if not, it starts automatically.
3. Connects to `/events/stream` for live data.
4. On successful connection, displays streamed metrics and logs.
5. If the connection fails, switches to degraded (local simulation) mode.
6. The dashboard updates at regular intervals (default: 2 seconds).
7. Pressing `Ctrl + C` triggers cleanup and restores terminal state.

---

 🧩 USAGE TIPS

* Use `tail -f system.log` to view live logs.
* Change `REFRESH=2` to `REFRESH=1` for faster updates.
* Enable Bash debugging with `set -x` at the top of the script.
* Use **landscape mode** in Termux for best layout visibility.
* Prevent multiple instances:

  ```bash
  [ -e /tmp/termux_monitor.lock ] && exit 1
  echo $$ > /tmp/termux_monitor.lock
  trap 'rm -f /tmp/termux_monitor.lock; exit 0' EXIT
  ```

---

## 🔒 SECURITY NOTES

* The script does not modify any system files outside the project directory.
* All network requests are confined to `127.0.0.1`.
* Dummy observer and patrol services run in passive mode.
* Safe to execute in Termux or Linux without root privileges.

---

 🏷️ TAGS

`DevOps` `Automation` `Termux` `Bash` `Node.js` `Monitoring` `Lightweight` `Open Source`

---

 📘 LICENSE

 No License.



