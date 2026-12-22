; Doppelklick-Installer fuer Windows: X4 Koop-Lobby (holt den X4MP-Mod beim Installieren)
#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif

[Setup]
AppId={{B7A0E2D4-5C1F-4E63-9A38-2F4D7C9B1E50}
AppName=X4 Koop-Lobby
AppVersion={#AppVersion}
AppPublisher=Lucy_Wolf
DefaultDirName={localappdata}\X4-Koop-Lobby
DisableProgramGroupPage=yes
DisableDirPage=yes
PrivilegesRequired=lowest
OutputDir=..\dist
OutputBaseFilename=X4-Koop-Setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
UninstallDisplayName=X4 Koop-Lobby

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "german"; MessagesFile: "compiler:Languages\German.isl"
Name: "french"; MessagesFile: "compiler:Languages\French.isl"
Name: "spanish"; MessagesFile: "compiler:Languages\Spanish.isl"
Name: "italian"; MessagesFile: "compiler:Languages\Italian.isl"
Name: "brazilianportuguese"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"
Name: "polish"; MessagesFile: "compiler:Languages\Polish.isl"
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"
Name: "turkish"; MessagesFile: "compiler:Languages\Turkish.isl"
Name: "japanese"; MessagesFile: "compiler:Languages\Japanese.isl"

[CustomMessages]
english.GameTitle=Select your X4 folder
english.GameDesc=The folder that contains X4.exe (Steam: ...\steamapps\common\X4 Foundations).
english.NoGame=X4.exe was not found in this folder. Please choose the X4 Foundations folder.
english.UiSafeAsk=The mod only loads when X4's "Protected UI Mode" is off. This lets extensions access your PC. Turn it off now?
english.Installing=Installing the co-op mod ...
german.GameTitle=X4-Ordner auswählen
german.GameDesc=Der Ordner mit der X4.exe (Steam: ...\steamapps\common\X4 Foundations).
german.NoGame=In diesem Ordner liegt keine X4.exe. Bitte den Ordner "X4 Foundations" wählen.
german.UiSafeAsk=Der Mod lädt nur, wenn der "Geschützte UI-Modus" von X4 aus ist. Dann dürfen Erweiterungen auf deinen PC zugreifen. Jetzt ausschalten?
german.Installing=Koop-Mod wird installiert ...
french.GameTitle=Choisir le dossier de X4
french.GameDesc=Le dossier contenant X4.exe (Steam : ...\steamapps\common\X4 Foundations).
french.NoGame=X4.exe est introuvable dans ce dossier. Choisissez le dossier X4 Foundations.
french.UiSafeAsk=Le mod ne se charge que si le « mode UI protégé » de X4 est désactivé. Les extensions peuvent alors accéder à votre PC. Le désactiver maintenant ?
french.Installing=Installation du mod coop ...
spanish.GameTitle=Elige la carpeta de X4
spanish.GameDesc=La carpeta que contiene X4.exe (Steam: ...\steamapps\common\X4 Foundations).
spanish.NoGame=No se encontró X4.exe en esta carpeta. Elige la carpeta X4 Foundations.
spanish.UiSafeAsk=El mod solo se carga si el "Modo de UI protegido" de X4 está desactivado. Así las extensiones pueden acceder a tu PC. ¿Desactivarlo ahora?
spanish.Installing=Instalando el mod cooperativo ...
italian.GameTitle=Seleziona la cartella di X4
italian.GameDesc=La cartella che contiene X4.exe (Steam: ...\steamapps\common\X4 Foundations).
italian.NoGame=X4.exe non trovato in questa cartella. Scegli la cartella X4 Foundations.
italian.UiSafeAsk=La mod si carica solo se la "Modalità UI protetta" di X4 è disattivata. Le estensioni potranno accedere al tuo PC. Disattivarla ora?
italian.Installing=Installazione della mod co-op ...
brazilianportuguese.GameTitle=Escolha a pasta do X4
brazilianportuguese.GameDesc=A pasta que contém o X4.exe (Steam: ...\steamapps\common\X4 Foundations).
brazilianportuguese.NoGame=X4.exe não foi encontrado nesta pasta. Escolha a pasta X4 Foundations.
brazilianportuguese.UiSafeAsk=O mod só carrega com o "Modo de UI protegido" do X4 desativado. Assim as extensões podem acessar o seu PC. Desativar agora?
brazilianportuguese.Installing=Instalando o mod cooperativo ...
polish.GameTitle=Wybierz folder X4
polish.GameDesc=Folder zawierający X4.exe (Steam: ...\steamapps\common\X4 Foundations).
polish.NoGame=Nie znaleziono X4.exe w tym folderze. Wybierz folder X4 Foundations.
polish.UiSafeAsk=Mod ładuje się tylko przy wyłączonym „Chronionym trybie UI" w X4. Rozszerzenia mogą wtedy uzyskać dostęp do komputera. Wyłączyć teraz?
polish.Installing=Instalowanie moda koop ...
russian.GameTitle=Выберите папку X4
russian.GameDesc=Папка с X4.exe (Steam: ...\steamapps\common\X4 Foundations).
russian.NoGame=В этой папке нет X4.exe. Выберите папку X4 Foundations.
russian.UiSafeAsk=Мод загружается только при выключенном «Защищённом режиме UI» в X4. Тогда расширения получают доступ к вашему ПК. Выключить сейчас?
russian.Installing=Установка кооп-мода ...
turkish.GameTitle=X4 klasörünü seçin
turkish.GameDesc=X4.exe dosyasını içeren klasör (Steam: ...\steamapps\common\X4 Foundations).
turkish.NoGame=Bu klasörde X4.exe bulunamadı. X4 Foundations klasörünü seçin.
turkish.UiSafeAsk=Mod yalnızca X4'ün "Korumalı UI Modu" kapalıyken yüklenir. Bu durumda uzantılar bilgisayarınıza erişebilir. Şimdi kapatılsın mı?
turkish.Installing=Koop modu yükleniyor ...
japanese.GameTitle=X4 のフォルダーを選択
japanese.GameDesc=X4.exe があるフォルダー（Steam: ...\steamapps\common\X4 Foundations）。
japanese.NoGame=このフォルダーに X4.exe がありません。X4 Foundations フォルダーを選んでください。
japanese.UiSafeAsk=X4 の「保護された UI モード」がオフのときだけ MOD が読み込まれます。オフにすると拡張機能が PC にアクセスできます。今すぐオフにしますか？
japanese.Installing=協力プレイ MOD をインストールしています ...

[Files]
Source: "..\ui\x4mp_menu.lua"; DestDir: "{app}\ui"; Flags: ignoreversion
Source: "..\x4koop\content.xml"; DestDir: "{app}\x4koop"; Flags: ignoreversion
Source: "..\x4koop\x4native.windows.json"; DestDir: "{app}\x4koop"; Flags: ignoreversion
Source: "..\x4koop\x4koop.cfg"; DestDir: "{app}\x4koop"; Flags: ignoreversion
Source: "..\x4koop\native\x4koop.dll"; DestDir: "{app}\x4koop\native"; Flags: ignoreversion
Source: "..\install-windows.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\uninstall-windows.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\x4-koop-starten.ps1"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autodesktop}\X4 Koop"; Filename: "powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -STA -File ""{app}\x4-koop-starten.ps1"""; WorkingDir: "{app}"
Name: "{autoprograms}\X4 Koop"; Filename: "powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -STA -File ""{app}\x4-koop-starten.ps1"""; WorkingDir: "{app}"

[Run]
Filename: "powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\install-windows.ps1"" -GameDir ""{code:GetGameDir}"" -Silent{code:UiSafeParam}"; StatusMsg: "{cm:Installing}"; Flags: runhidden waituntilterminated

[UninstallRun]
Filename: "powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\uninstall-windows.ps1"" -Silent"; RunOnceId: "x4koop-uninstall"; Flags: runhidden waituntilterminated

[Code]
var
  GamePage: TInputDirWizardPage;
  UiSafe: Boolean;
  Found: Boolean;

function Candidate(const P: String): Boolean;
begin
  Result := FileExists(AddBackslash(P) + 'X4.exe');
end;

function FindGame: String;
var
  Steam: String;
begin
  Result := '';
  if RegQueryStringValue(HKCU, 'Software\Valve\Steam', 'SteamPath', Steam) then
  begin
    StringChangeEx(Steam, '/', '\', True);
    if Candidate(Steam + '\steamapps\common\X4 Foundations') then
      Result := Steam + '\steamapps\common\X4 Foundations';
  end;
  if (Result = '') and Candidate(ExpandConstant('{pf32}') + '\Steam\steamapps\common\X4 Foundations') then
    Result := ExpandConstant('{pf32}') + '\Steam\steamapps\common\X4 Foundations';
  if (Result = '') and Candidate('D:\SteamLibrary\steamapps\common\X4 Foundations') then
    Result := 'D:\SteamLibrary\steamapps\common\X4 Foundations';
  if (Result = '') and Candidate('E:\SteamLibrary\steamapps\common\X4 Foundations') then
    Result := 'E:\SteamLibrary\steamapps\common\X4 Foundations';
end;

procedure InitializeWizard;
var
  P: String;
begin
  GamePage := CreateInputDirPage(wpWelcome, CustomMessage('GameTitle'), '', CustomMessage('GameDesc'), False, '');
  GamePage.Add('');
  P := ExpandConstant('{param:GAMEDIR|}');
  if P = '' then P := FindGame;
  GamePage.Values[0] := P;
  Found := Candidate(P);
  UiSafe := True;
end;

function ShouldSkipPage(PageID: Integer): Boolean;
begin
  // X4 gefunden: keine Ordnerfrage, weniger Klicks
  Result := Found and (PageID = GamePage.ID);
end;

function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;
  if Found and (CurPageID = wpWelcome) then
    UiSafe := SuppressibleMsgBox(CustomMessage('UiSafeAsk'), mbConfirmation, MB_YESNO, IDYES) = IDYES;
  if CurPageID = GamePage.ID then
  begin
    if not Candidate(GamePage.Values[0]) then
    begin
      SuppressibleMsgBox(CustomMessage('NoGame'), mbError, MB_OK, IDOK);
      Result := False;
    end
    else
      UiSafe := SuppressibleMsgBox(CustomMessage('UiSafeAsk'), mbConfirmation, MB_YESNO, IDYES) = IDYES;
  end;
end;

function GetGameDir(Param: String): String;
begin
  Result := GamePage.Values[0];
end;

function UiSafeParam(Param: String): String;
begin
  if UiSafe then Result := ' -SetUiSafe' else Result := '';
end;
