package config

import (
	"bytes"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"testing"
)

func TestCrashLogPathAndWriteCapping(t *testing.T) {
	p, err := CrashLogPath()
	if err != nil {
		t.Fatalf("CrashLogPath failed: %v", err)
	}
	if !strings.HasSuffix(p, filepath.Join(AppName, "crash.log")) {
		t.Fatalf("unexpected crash log path %q", p)
	}

	dir := t.TempDir()
	logPath := filepath.Join(dir, "nested", "crash.log")

	// No file should be created when recovered is nil.
	if err := WriteCrashLog(logPath, AppVersion, "main", nil, []byte("stack")); err != nil {
		t.Fatalf("WriteCrashLog(nil) failed: %v", err)
	}
	if _, statErr := os.Stat(logPath); !os.IsNotExist(statErr) {
		t.Fatalf("expected no crash log created for nil panic, statErr=%v", statErr)
	}

	if err := WriteCrashLog(logPath, "2.2.0", "uia_tray", "boom", []byte("goroutine 1 [running]")); err != nil {
		t.Fatalf("WriteCrashLog failed: %v", err)
	}
	data, err := os.ReadFile(logPath)
	if err != nil {
		t.Fatalf("ReadFile failed: %v", err)
	}
	txt := string(data)
	for _, want := range []string{"v2.2.0", "(uia_tray)", "boom", "goroutine 1 [running]"} {
		if !strings.Contains(txt, want) {
			t.Fatalf("crash log missing %q: %s", want, txt)
		}
	}

	// Repeated large writes must stay capped at maxCrashLogBytes and keep the newest entry.
	hugeStack := bytes.Repeat([]byte("frame()\n"), 6000)
	for i := 0; i < 4; i++ {
		if err := WriteCrashLog(logPath, "2.2.0", "speedtest", "overflow-test", hugeStack); err != nil {
			t.Fatalf("WriteCrashLog loop %d failed: %v", i, err)
		}
	}
	if err := WriteCrashLog(logPath, "2.2.0", "main", "final-marker", []byte("end-stack")); err != nil {
		t.Fatalf("WriteCrashLog final failed: %v", err)
	}
	finalData, err := os.ReadFile(logPath)
	if err != nil {
		t.Fatalf("ReadFile final failed: %v", err)
	}
	if len(finalData) > maxCrashLogBytes {
		t.Fatalf("crash log exceeded cap: got %d bytes, max %d", len(finalData), maxCrashLogBytes)
	}
	if !strings.Contains(string(finalData), "final-marker") {
		t.Fatal("expected newest crash entry to be preserved after capping")
	}
}

func TestWriteCrashLogConcurrent(t *testing.T) {
	logPath := filepath.Join(t.TempDir(), "crash.log")
	var wg sync.WaitGroup
	for i := 0; i < 8; i++ {
		wg.Add(1)
		go func(id int) {
			defer wg.Done()
			for j := 0; j < 5; j++ {
				if err := WriteCrashLog(logPath, AppVersion, "race", id*10+j, []byte("stack-line\n")); err != nil {
					t.Errorf("WriteCrashLog failed: %v", err)
				}
			}
		}(i)
	}
	wg.Wait()
	data, err := os.ReadFile(logPath)
	if err != nil {
		t.Fatalf("ReadFile failed: %v", err)
	}
	if len(data) == 0 || len(data) > maxCrashLogBytes {
		t.Fatalf("unexpected crash log size: %d", len(data))
	}
}
