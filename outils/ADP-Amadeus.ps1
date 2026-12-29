# ADP vers Amadeus : copie avec tableaux, gras et souligné (ADP 13.9.0)
#
# Edge et Chrome ne laissent pas une page web écrire le format RTF dans le presse-papiers ; or l'éditeur d'Amadeus ne lit que le RTF
# (d'où le détour par Word). Le bouton « copier pour Amadeus » d'ADP copie donc le compte rendu en RTF sous forme de texte ; ce script le
# relit et le repose dans le presse-papiers comme vrai RTF (avec sa version en texte brut), comme le ferait Word. Il ne modifie rien d'autre,
# n'envoie rien sur le réseau et ne touche qu'à un texte marqué par ADP.
#
# Mise en place (une fois) : clic droit sur ce fichier > « Exécuter avec PowerShell », puis « Oui » : le script se copie dans
# %LOCALAPPDATA%\ADP et crée sur le bureau le raccourci « ADP vers Amadeus », touche Ctrl+Alt+R.
# Usage : dans ADP, « copier pour Amadeus » ; Ctrl+Alt+R (un son confirme) ; Ctrl+V dans Amadeus.
param([switch]$Installer)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
$titre = 'ADP vers Amadeus'
$marque = '\*\adpcopie'

function Lire-Texte {
  for($i = 0; $i -lt 10; $i++){
    try { $t = [System.Windows.Forms.Clipboard]::GetText(); if($null -eq $t){ return '' } return $t } catch { Start-Sleep -Milliseconds 100 }
  }
  return ''
}

function Installer-Raccourci {
  $dossier = Join-Path $env:LOCALAPPDATA 'ADP'
  New-Item -ItemType Directory -Force -Path $dossier | Out-Null
  $cible = Join-Path $dossier 'ADP-Amadeus.ps1'
  if($PSCommandPath -and ($PSCommandPath -ne $cible)){ Copy-Item -LiteralPath $PSCommandPath -Destination $cible -Force }
  $ws = New-Object -ComObject WScript.Shell
  $lnk = $ws.CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'ADP vers Amadeus.lnk'))
  $lnk.TargetPath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
  $lnk.Arguments = '-NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File "' + $cible + '"'
  $lnk.Hotkey = 'CTRL+ALT+R'
  $lnk.WindowStyle = 7
  $lnk.Description = 'ADP : copie pour Amadeus (RTF)'
  $lnk.Save()
  [System.Windows.Forms.MessageBox]::Show(
    "Raccourci créé sur le bureau : « ADP vers Amadeus », touche Ctrl+Alt+R.`n`n" +
    "Dans ADP : « copier pour Amadeus », puis Ctrl+Alt+R, puis Ctrl+V dans Amadeus.`n`n" +
    "Le raccourci doit rester sur le bureau pour que la touche fonctionne.", $titre) | Out-Null
}

try {
  $t = Lire-Texte
  $adp = $t.StartsWith('{\rtf1') -and $t.Contains($marque)
  if($Installer){ Installer-Raccourci; exit 0 }
  if(-not $adp){
    $r = [System.Windows.Forms.MessageBox]::Show(
      "Le presse-papiers ne contient pas de texte copié avec « copier pour Amadeus » dans ADP.`n`n" +
      "Créer (ou recréer) le raccourci clavier Ctrl+Alt+R sur le bureau ?", $titre, 'YesNo', 'Question')
    if($r -eq 'Yes'){ Installer-Raccourci }
    exit 0
  }
  # la version texte brut, lue par un RichTextBox (contrôle des éditeurs de Windows) : elle prouve aussi que le RTF est lisible
  $rtb = New-Object System.Windows.Forms.RichTextBox
  $rtb.Rtf = $t
  $d = New-Object System.Windows.Forms.DataObject
  $d.SetData([System.Windows.Forms.DataFormats]::Rtf, $t)
  $d.SetData([System.Windows.Forms.DataFormats]::UnicodeText, $rtb.Text)
  $ok = $false
  for($i = 0; $i -lt 10 -and -not $ok; $i++){
    try { [System.Windows.Forms.Clipboard]::SetDataObject($d, $true); $ok = $true } catch { Start-Sleep -Milliseconds 100 }
  }
  if(-not $ok){ throw 'Presse-papiers occupé par une autre application : réessayez.' }
  [System.Media.SystemSounds]::Asterisk.Play()
} catch {
  [System.Windows.Forms.MessageBox]::Show("Conversion impossible : " + $_.Exception.Message, $titre, 'OK', 'Warning') | Out-Null
  exit 1
}
