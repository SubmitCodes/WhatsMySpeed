#ifndef AppVersion
  #define AppVersion "2.3.0"
#endif
#ifndef SourceExe
  #define SourceExe "..\..\WhatsMySpeed.exe"
#endif
#ifndef OutputDir
  #define OutputDir "..\..\dist\setup"
#endif
#ifndef OutputBaseFilename
  #define OutputBaseFilename "WhatsMySpeed-v" + AppVersion + "-win-x64-setup"
#endif

[Setup]
AppId={{E208ED6D-EF6E-4953-BAF1-16117F273C1E}
AppName=WhatsMySpeed
AppVersion={#AppVersion}
AppVerName=WhatsMySpeed {#AppVersion}
AppPublisher=WhatsMySpeed Contributors
AppPublisherURL=https://github.com/theshubh77/WhatsMySpeed
AppSupportURL=https://github.com/theshubh77/WhatsMySpeed/issues
AppUpdatesURL=https://github.com/theshubh77/WhatsMySpeed/releases
SetupMutex=Local\WhatsMySpeed_Setup_Mutex
DefaultDirName={autopf}\WhatsMySpeed
DefaultGroupName=WhatsMySpeed
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
#if VER >= EncodeVer(6,3,0)
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
#else
ArchitecturesAllowed=x64
ArchitecturesInstallIn64BitMode=x64
#endif
OutputDir={#OutputDir}
OutputBaseFilename={#OutputBaseFilename}
SetupIconFile=..\..\assets\app\app.ico
LicenseFile=..\..\LICENSE
UninstallDisplayIcon={app}\WhatsMySpeed.exe
UninstallDisplayName=WhatsMySpeed
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
CloseApplicationsFilter=WhatsMySpeed.exe
RestartApplications=no
VersionInfoVersion={#AppVersion}.0
VersionInfoProductName=WhatsMySpeed
VersionInfoProductVersion={#AppVersion}
VersionInfoCompany=WhatsMySpeed Contributors
VersionInfoDescription=WhatsMySpeed Setup
VersionInfoCopyright=Copyright (c) 2026 Shubham Bhamare (MIT License)

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#SourceExe}"; DestDir: "{app}"; DestName: "WhatsMySpeed.exe"; Flags: ignoreversion
Source: "..\..\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\README.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\PRIVACY.md"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\WhatsMySpeed"; Filename: "{app}\WhatsMySpeed.exe"
Name: "{autodesktop}\WhatsMySpeed"; Filename: "{app}\WhatsMySpeed.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\WhatsMySpeed.exe"; Description: "{cm:LaunchProgram,WhatsMySpeed}"; Flags: nowait postinstall skipifsilent

[Code]
const
  WM_CLOSE = $0010;
  PROCESS_QUERY_LIMITED_INFORMATION = $1000;
  SYNCHRONIZE = $00100000;
  WAIT_OBJECT_0 = 0;
  SingleInstanceMutex = 'Local\WhatsMySpeed_SingleInstance_Mutex';
  HostWindowClass = 'WhatsMySpeedHostWindow';
  RunRegKey = 'Software\Microsoft\Windows\CurrentVersion\Run';
  StartupApprovedRunKey = 'Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run';
  AppRegValueName = 'WhatsMySpeed';
  CloseTimeoutMs = 5000;
  MutexWaitMs = 2000;

function FindWindowExW(hwndParent, hwndChildAfter: HWND; lpszClass: string; lpszWindow: Longint): HWND;
  external 'FindWindowExW@user32.dll stdcall';
function GetWindowThreadProcessId(hWnd: HWND; var lpdwProcessId: DWORD): DWORD;
  external 'GetWindowThreadProcessId@user32.dll stdcall';
function PostMessageW(hWnd: HWND; Msg: UINT; wParam: Longint; lParam: Longint): Longint;
  external 'PostMessageW@user32.dll stdcall';
function IsWindow(hWnd: HWND): Longint;
  external 'IsWindow@user32.dll stdcall';
function OpenProcess(dwDesiredAccess: DWORD; bInheritHandle: Longint; dwProcessId: DWORD): THandle;
  external 'OpenProcess@kernel32.dll stdcall';
function CloseHandle(hObject: THandle): Longint;
  external 'CloseHandle@kernel32.dll stdcall';
function QueryFullProcessImageNameW(hProcess: THandle; dwFlags: DWORD; lpExeName: string; var lpdwSize: DWORD): Longint;
  external 'QueryFullProcessImageNameW@kernel32.dll stdcall';
function WaitForSingleObject(hHandle: THandle; dwMilliseconds: DWORD): DWORD;
  external 'WaitForSingleObject@kernel32.dll stdcall';

function NormalizePath(const P: string): string;
var
  S: string;
begin
  S := Trim(P);
  if Copy(S, 1, 4) = '\\?\' then
    Delete(S, 1, 4);
  Result := LowerCase(RemoveBackslashUnlessRoot(S));
end;

function GetInstalledExePath(): string;
var
  Dir: string;
begin
  Dir := NormalizePath(ExpandConstant('{app}'));
  while (Length(Dir) > 0) and (Dir[Length(Dir)] = '\') do
    Delete(Dir, Length(Dir), 1);
  Result := Dir + '\whatsmyspeed.exe';
end;

function GetProcessExePath(PID: DWORD): string;
var
  Proc: THandle;
  Buf: string;
  BufLen: DWORD;
begin
  Result := '';
  if PID = 0 then
    Exit;
  Proc := OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, 0, PID);
  if Proc = 0 then
    Exit;
  try
    BufLen := 1024;
    SetLength(Buf, BufLen);
    if QueryFullProcessImageNameW(Proc, 0, Buf, BufLen) <> 0 then
    begin
      SetLength(Buf, BufLen);
      Result := NormalizePath(Buf);
      Exit;
    end;
    BufLen := 32768;
    SetLength(Buf, BufLen);
    if QueryFullProcessImageNameW(Proc, 0, Buf, BufLen) <> 0 then
    begin
      SetLength(Buf, BufLen);
      Result := NormalizePath(Buf);
    end;
  finally
    CloseHandle(Proc);
  end;
end;

function IsStoreExePath(const ExePath: string): Boolean;
begin
  Result := Pos('\windowsapps\', ExePath) > 0;
end;

function CloseWindowAndWait(Wnd: HWND; PID: DWORD; TimeoutMs: Integer): Boolean;
var
  WaitProc: THandle;
  Elapsed: Integer;
begin
  Result := False;
  if IsWindow(Wnd) = 0 then
  begin
    Result := True;
    Exit;
  end;
  WaitProc := 0;
  if PID <> 0 then
    WaitProc := OpenProcess(SYNCHRONIZE, 0, PID);
  try
    if PostMessageW(Wnd, WM_CLOSE, 0, 0) = 0 then
      Exit;
    Elapsed := 0;
    while (IsWindow(Wnd) <> 0) and (Elapsed < TimeoutMs) do
    begin
      Sleep(100);
      Elapsed := Elapsed + 100;
    end;
    if IsWindow(Wnd) <> 0 then
      Exit;
    if WaitProc <> 0 then
    begin
      if TimeoutMs > Elapsed then
      begin
        if WaitForSingleObject(WaitProc, DWORD(TimeoutMs - Elapsed)) <> WAIT_OBJECT_0 then
          Exit;
      end
      else
      begin
        // Window vanished right on the final tick; allow a brief grace wait for process exit/file unlock.
        if WaitForSingleObject(WaitProc, 250) <> WAIT_OBJECT_0 then
          Exit;
      end;
    end;
    Result := True;
  finally
    if WaitProc <> 0 then
      CloseHandle(WaitProc);
  end;
end;

function WaitForMutexClear(TimeoutMs: Integer): Boolean;
var
  Elapsed: Integer;
begin
  Elapsed := 0;
  while CheckForMutexes(SingleInstanceMutex) and (Elapsed < TimeoutMs) do
  begin
    Sleep(100);
    Elapsed := Elapsed + 100;
  end;
  Result := not CheckForMutexes(SingleInstanceMutex);
end;

function PrepareToInstall(var NeedsRestart: Boolean): string;
var
  Wnd: HWND;
  PID: DWORD;
  ExePath: string;
  SawStore: Boolean;
  CloseFailed: Boolean;
  PromptMsg: string;
  Choice: Integer;
begin
  Result := '';
  NeedsRestart := False;

  while True do
  begin
    SawStore := False;
    CloseFailed := False;
    Wnd := FindWindowExW(0, 0, HostWindowClass, 0);
    while Wnd <> 0 do
    begin
      PID := 0;
      GetWindowThreadProcessId(Wnd, PID);
      ExePath := GetProcessExePath(PID);
      if IsStoreExePath(ExePath) then
      begin
        SawStore := True;
        Break;
      end;
      if not CloseWindowAndWait(Wnd, PID, CloseTimeoutMs) then
      begin
        CloseFailed := True;
        Break;
      end;
      // Restart scan from 0 because Wnd was just destroyed (passing a destroyed hwndChildAfter stops FindWindowExW).
      Wnd := FindWindowExW(0, 0, HostWindowClass, 0);
    end;

    if SawStore then
    begin
      PromptMsg :=
        'The Microsoft Store version of WhatsMySpeed is currently running.' + #13#10 + #13#10 +
        'Please close it first (or uninstall it from Windows Settings > Apps if you are switching to the Setup version), then click Retry.';
      if WizardSilent then
      begin
        Result := PromptMsg;
        Exit;
      end;
      Choice := MsgBox(PromptMsg, mbInformation, MB_RETRYCANCEL);
      if Choice = IDCANCEL then
      begin
        Result := 'Setup was cancelled because the Microsoft Store version of WhatsMySpeed is still running.';
        Exit;
      end;
      Continue;
    end;

    if CloseFailed or (not WaitForMutexClear(MutexWaitMs)) then
    begin
      PromptMsg :=
        'WhatsMySpeed is currently running and could not be closed automatically (for example, it may be running as Administrator or waiting on a dialog).' + #13#10 + #13#10 +
        'Please close all running instances from the system tray and click Retry, or Cancel to exit.';
      if WizardSilent then
      begin
        Result := PromptMsg;
        Exit;
      end;
      Choice := MsgBox(PromptMsg, mbError, MB_RETRYCANCEL);
      if Choice = IDCANCEL then
      begin
        Result := 'Setup was cancelled because WhatsMySpeed is still running.';
        Exit;
      end;
      Continue;
    end;

    Break;
  end;
end;

function InitializeUninstall(): Boolean;
var
  Wnd: HWND;
  PID: DWORD;
  ExePath: string;
  OwnExe: string;
  CloseFailed: Boolean;
  PromptMsg: string;
  Choice: Integer;
begin
  Result := True;
  OwnExe := GetInstalledExePath();

  while True do
  begin
    CloseFailed := False;
    Wnd := FindWindowExW(0, 0, HostWindowClass, 0);
    while Wnd <> 0 do
    begin
      PID := 0;
      GetWindowThreadProcessId(Wnd, PID);
      ExePath := GetProcessExePath(PID);
      // Only auto-close this Setup install; leave separate Portable or MS Store copies running.
      if (ExePath <> '') and (ExePath = OwnExe) then
      begin
        if not CloseWindowAndWait(Wnd, PID, CloseTimeoutMs) then
        begin
          CloseFailed := True;
          Break;
        end;
        // Restart scan from 0 because Wnd was just destroyed.
        Wnd := FindWindowExW(0, 0, HostWindowClass, 0);
        Continue;
      end;
      Wnd := FindWindowExW(0, Wnd, HostWindowClass, 0);
    end;

    if not CloseFailed then
      Exit;

    PromptMsg :=
      'WhatsMySpeed is currently running and could not be closed automatically (for example, it may be running as Administrator or waiting on a dialog).' + #13#10 + #13#10 +
      'Please close it from the system tray and click Retry, or Cancel to exit uninstall.';
    if UninstallSilent then
    begin
      Result := False;
      Exit;
    end;
    Choice := MsgBox(PromptMsg, mbError, MB_RETRYCANCEL);
    if Choice = IDCANCEL then
    begin
      Result := False;
      Exit;
    end;
  end;
end;

function IsPortableInstanceRunning(): Boolean;
var
  Wnd: HWND;
  PID: DWORD;
  ExePath: string;
  OwnExe: string;
begin
  Result := False;
  OwnExe := GetInstalledExePath();
  Wnd := FindWindowExW(0, 0, HostWindowClass, 0);
  while Wnd <> 0 do
  begin
    PID := 0;
    GetWindowThreadProcessId(Wnd, PID);
    ExePath := GetProcessExePath(PID);
    if (ExePath <> '') and (ExePath <> OwnExe) and (not IsStoreExePath(ExePath)) then
    begin
      Result := True;
      Exit;
    end;
    Wnd := FindWindowExW(0, Wnd, HostWindowClass, 0);
  end;
end;

function ShouldPurgeDataSilent(): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 1 to ParamCount do
  begin
    if CompareText(ParamStr(I), '/PURGEDATA') = 0 then
    begin
      Result := True;
      Exit;
    end;
  end;
end;

procedure RemoveOwnAutoStartEntries();
var
  RunVal: string;
  InstalledExe: string;
begin
  if RegQueryStringValue(HKEY_CURRENT_USER, RunRegKey, AppRegValueName, RunVal) then
  begin
    InstalledExe := GetInstalledExePath();
    RunVal := LowerCase(Trim(RunVal));
    // Only remove autostart if it points at this Setup install, preserving any separate portable copy.
    if (RunVal = InstalledExe) or (Pos('"' + InstalledExe + '"', RunVal) = 1) or (Pos(InstalledExe + ' ', RunVal) = 1) then
    begin
      RegDeleteValue(HKEY_CURRENT_USER, RunRegKey, AppRegValueName);
      RegDeleteValue(HKEY_CURRENT_USER, StartupApprovedRunKey, AppRegValueName);
    end;
  end;
end;

function PromptDeleteUserData(PortableRunning: Boolean): Boolean;
var
  Form: TSetupForm;
  Heading: TNewStaticText;
  Body: TNewStaticText;
  DeleteCheck: TNewCheckBox;
  FinishBtn: TNewButton;
  FormH: Integer;
  CheckTop: Integer;
  BtnTop: Integer;
  BodyText: string;
begin
  Result := False;
  if PortableRunning then
  begin
    FormH := 228;
    CheckTop := 136;
    BtnTop := 180;
    BodyText :=
      'Your saved settings, traffic history, and crash logs are kept by default.' + #13#10 +
      'Note: a portable copy of WhatsMySpeed is currently running and shares this folder.';
  end
  else
  begin
    FormH := 200;
    CheckTop := 108;
    BtnTop := 152;
    BodyText :=
      'Your saved settings, traffic history, and crash logs are kept by default so you can reinstall or upgrade without losing data.';
  end;

#if VER >= EncodeVer(6,6,0)
  Form := CreateCustomForm(468, FormH, True, True);
#else
  Form := CreateCustomForm;
#endif
  try
#if VER < EncodeVer(6,6,0)
    Form.ClientWidth := ScaleX(468);
    Form.ClientHeight := ScaleY(FormH);
#endif
    Form.Caption := 'WhatsMySpeed Uninstall';
    Form.Position := poScreenCenter;

    Heading := TNewStaticText.Create(Form);
    Heading.Parent := Form;
    Heading.Left := ScaleX(22);
    Heading.Top := ScaleY(20);
    Heading.Width := ScaleX(424);
    Heading.AutoSize := False;
    Heading.Height := ScaleY(28);
    Heading.Font.Size := 11;
    Heading.Font.Style := [fsBold];
    Heading.Caption := 'WhatsMySpeed has been removed from your computer.';

    Body := TNewStaticText.Create(Form);
    Body.Parent := Form;
    Body.Left := ScaleX(22);
    Body.Top := ScaleY(54);
    Body.Width := ScaleX(424);
    Body.AutoSize := False;
    if PortableRunning then
      Body.Height := ScaleY(72)
    else
      Body.Height := ScaleY(46);
    Body.WordWrap := True;
    Body.Font.Size := 10;
    Body.Caption := BodyText;

    DeleteCheck := TNewCheckBox.Create(Form);
    DeleteCheck.Parent := Form;
    DeleteCheck.Left := ScaleX(22);
    DeleteCheck.Top := ScaleY(CheckTop);
    DeleteCheck.Width := ScaleX(424);
    DeleteCheck.Height := ScaleY(26);
    DeleteCheck.Font.Size := 10;
    DeleteCheck.Caption := 'Also delete saved data (%APPDATA%\WhatsMySpeed)';
    DeleteCheck.Checked := False;

    FinishBtn := TNewButton.Create(Form);
    FinishBtn.Parent := Form;
    FinishBtn.Left := ScaleX(348);
    FinishBtn.Top := ScaleY(BtnTop);
    FinishBtn.Width := ScaleX(98);
    FinishBtn.Height := ScaleY(30);
    FinishBtn.Font.Size := 10;
    FinishBtn.Caption := 'Finish';
    FinishBtn.ModalResult := mrOk;
    FinishBtn.Default := True;
    FinishBtn.Cancel := True;

    if Form.ShowModal = mrOk then
      Result := DeleteCheck.Checked;
  finally
    Form.Free;
  end;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  DataDir: string;
  Deleted: Boolean;
begin
  if CurUninstallStep = usPostUninstall then
  begin
    RemoveOwnAutoStartEntries();
    DataDir := ExpandConstant('{userappdata}\WhatsMySpeed');
    if DirExists(DataDir) then
    begin
      Deleted := True;
      if UninstallSilent then
      begin
        if ShouldPurgeDataSilent() then
          Deleted := DelTree(DataDir, True, True, True);
      end
      else
      begin
        if PromptDeleteUserData(IsPortableInstanceRunning()) then
          Deleted := DelTree(DataDir, True, True, True);
      end;
      if (not Deleted) and (not UninstallSilent) then
        MsgBox('Some files in ' + DataDir + ' could not be deleted (they may still be in use). You can remove that folder manually.', mbInformation, MB_OK);
    end;
  end;
end;
