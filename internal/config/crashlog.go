package config

import (
	"bytes"
	"fmt"
	"os"
	"path/filepath"
	"runtime/debug"
	"sync"
	"time"
)

const maxCrashLogBytes = 64 * 1024

var crashLogMu sync.Mutex

// CrashLogPath returns the local crash log path alongside config.json.
func CrashLogPath() (string, error) {
	cfgPath, err := ConfigPath()
	if err != nil {
		return "", err
	}
	return filepath.Join(filepath.Dir(cfgPath), "crash.log"), nil
}

// WriteCrashLog appends a recovered panic entry to path, capping total file size at maxCrashLogBytes.
// It is only invoked when a panic occurs, so no file is created during healthy runs.
func WriteCrashLog(path, appVersion, context string, recovered any, stack []byte) error {
	if path == "" || recovered == nil {
		return nil
	}
	crashLogMu.Lock()
	defer crashLogMu.Unlock()

	dir := filepath.Dir(path)
	if err := os.MkdirAll(dir, 0o755); err != nil {
		return fmt.Errorf("create crash log dir %q: %w", dir, err)
	}

	if context == "" {
		context = "app"
	}
	entry := fmt.Sprintf(
		"[%s] v%s (%s): %v\n%s\n",
		time.Now().UTC().Format(time.RFC3339),
		appVersion,
		context,
		recovered,
		string(stack),
	)
	entryBytes := []byte(entry)

	var combined []byte
	if existing, err := os.ReadFile(path); err == nil && len(existing) > 0 {
		if len(entryBytes) >= maxCrashLogBytes {
			combined = entryBytes[len(entryBytes)-maxCrashLogBytes:]
		} else {
			keep := maxCrashLogBytes - len(entryBytes)
			if len(existing) > keep {
				tail := existing[len(existing)-keep:]
				if nl := bytes.IndexByte(tail, '\n'); nl >= 0 && nl+1 < len(tail) {
					tail = tail[nl+1:]
				}
				existing = tail
			}
			combined = make([]byte, 0, len(existing)+len(entryBytes))
			combined = append(combined, existing...)
			combined = append(combined, entryBytes...)
		}
	} else {
		if len(entryBytes) > maxCrashLogBytes {
			combined = entryBytes[len(entryBytes)-maxCrashLogBytes:]
		} else {
			combined = entryBytes
		}
	}

	tmp, err := os.CreateTemp(dir, "crash-*.tmp")
	if err != nil {
		return fmt.Errorf("create temp crash log: %w", err)
	}
	tmpPath := tmp.Name()
	cleanup := true
	defer func() {
		if cleanup {
			_ = os.Remove(tmpPath)
		}
	}()
	if _, err := tmp.Write(combined); err != nil {
		_ = tmp.Close()
		return fmt.Errorf("write temp crash log: %w", err)
	}
	if err := tmp.Sync(); err != nil {
		_ = tmp.Close()
		return fmt.Errorf("sync temp crash log: %w", err)
	}
	if err := tmp.Close(); err != nil {
		return fmt.Errorf("close temp crash log: %w", err)
	}
	if err := os.Rename(tmpPath, path); err != nil {
		return fmt.Errorf("replace crash log %q: %w", path, err)
	}
	cleanup = false
	return nil
}

// LogRecoveredPanic writes a recovered panic and current goroutine stack trace to CrashLogPath.
// Call this directly inside a defer after recover() returns non-nil.
func LogRecoveredPanic(context string, recovered any) {
	if recovered == nil {
		return
	}
	path, err := CrashLogPath()
	if err != nil {
		return
	}
	_ = WriteCrashLog(path, AppVersion, context, recovered, debug.Stack())
}
