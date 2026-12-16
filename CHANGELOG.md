## 1.0.1

* Migrate to built-in Kotlin, which removes the Kotlin Gradle Plugin warning when building apps
* Require Flutter 3.44 / Dart 3.12 or later

## 1.0.0

* 🎉 Initial release
* Device discovery via Android USB Host API
* Connect/disconnect with automatic permission handling (30s timeout)
* Raw byte printing with chunked 16KB transfers and speed metrics
* Hardware status via ESC/POS DLE EOT commands (n=2, 3, 4):
  - Paper status (OK, near end, empty)
  - Cover status (open/closed)
  - Error status (cutter, unrecoverable, auto-recoverable)
* Auto-reconnect by VID/PID
* Print queue with 3 retries
* Paper warning stream (global alerts)
* Printer alert stream (cover, paper, slow transfers, queued jobs)
* Status polling every 30 seconds while connected
* Native text encoding for accented characters (CP850, CP858, CP1252, and more)
* Structured logging (circular buffer, persisted to disk)
* USB event stream (attach, detach, connection_lost)
* Connection state stream
* Real connection verification via bulk transfer test
