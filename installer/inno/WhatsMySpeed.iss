#ifndef AppVersion
  #define AppVersion "2.2.1"
#endif
#ifndef SourceExe
  #define SourceExe "..\..\WhatsMySpeed.exe"
#endif
#ifndef OutputDir
  #define OutputDir "..\..\dist\setup"
#endif
#ifndef OutputBaseFilename
  #define OutputBaseFilename "WhatsMySpeed-" + AppVersion + "-win-x64-setup"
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
AppMutex=Local\WhatsMySpeed_SingleInstance_Mutex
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
  RunRegKey = 'Software\Microsoft\Windows\CurrentVersion\Run';
  StartupApprovedRunKey = 'Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run';
  AppRegValueName = 'WhatsMySpeed';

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
    InstalledExe := LowerCase(ExpandConstant('{app}\WhatsMySpeed.exe'));
    RunVal := LowerCase(Trim(RunVal));
    // Only remove autostart if it points at this Setup install, preserving any separate portable copy.
    if (RunVal = InstalledExe) or (Pos('"' + InstalledExe + '"', RunVal) = 1) or (Pos(InstalledExe + ' ', RunVal) = 1) then
    begin
      RegDeleteValue(HKEY_CURRENT_USER, RunRegKey, AppRegValueName);
      RegDeleteValue(HKEY_CURRENT_USER, StartupApprovedRunKey, AppRegValueName);
    end;
  end;
end;

function PromptDeleteUserData(): Boolean;
var
  Form: TSetupForm;
  Heading: TNewStaticText;
  Body: TNewStaticText;
  DeleteCheck: TNewCheckBox;
  FinishBtn: TNewButton;
begin
  Result := False;
#if VER >= EncodeVer(6,6,0)
  Form := CreateCustomForm(420, 168, True, True);
#else
  Form := CreateCustomForm;
#endif
  try
#if VER < EncodeVer(6,6,0)
    Form.ClientWidth := ScaleX(420);
    Form.ClientHeight := ScaleY(168);
#endif
    Form.Caption := 'WhatsMySpeed Uninstall';
    Form.Position := poScreenCenter;

    Heading := TNewStaticText.Create(Form);
    Heading.Parent := Form;
    Heading.Left := ScaleX(20);
    Heading.Top := ScaleY(18);
    Heading.Width := ScaleX(380);
    Heading.AutoSize := False;
    Heading.Height := ScaleY(24);
    Heading.Font.Style := [fsBold];
    Heading.Caption := 'WhatsMySpeed has been removed from your computer.';

    Body := TNewStaticText.Create(Form);
    Body.Parent := Form;
    Body.Left := ScaleX(20);
    Body.Top := ScaleY(46);
    Body.Width := ScaleX(380);
    Body.AutoSize := False;
    Body.Height := ScaleY(36);
    Body.WordWrap := True;
    Body.Caption := 'Your saved settings, traffic history, and crash logs are kept by default so you can reinstall or upgrade without losing data.';

    DeleteCheck := TNewCheckBox.Create(Form);
    DeleteCheck.Parent := Form;
    DeleteCheck.Left := ScaleX(20);
    DeleteCheck.Top := ScaleY(90);
    DeleteCheck.Width := ScaleX(380);
    DeleteCheck.Height := ScaleY(24);
    DeleteCheck.Caption := 'Also delete saved data (%APPDATA%\WhatsMySpeed)';
    DeleteCheck.Checked := False;

    FinishBtn := TNewButton.Create(Form);
    FinishBtn.Parent := Form;
    FinishBtn.Left := ScaleX(312);
    FinishBtn.Top := ScaleY(126);
    FinishBtn.Width := ScaleX(88);
    FinishBtn.Height := ScaleY(26);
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
begin
  if CurUninstallStep = usPostUninstall then
  begin
    RemoveOwnAutoStartEntries();
    DataDir := ExpandConstant('{userappdata}\WhatsMySpeed');
    if DirExists(DataDir) then
    begin
      if UninstallSilent then
      begin
        if ShouldPurgeDataSilent() then
          DelTree(DataDir, True, True, True);
      end
      else
      begin
        if PromptDeleteUserData() then
          DelTree(DataDir, True, True, True);
      end;
    end;
  end;
end;
