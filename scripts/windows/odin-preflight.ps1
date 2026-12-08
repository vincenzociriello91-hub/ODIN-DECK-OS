[CmdletBinding()]
param(
    [string]$Package,
    [string]$ExpectedSha256,
    [switch]$DevelopmentBaseline,
    [switch]$NonInteractive
)

$ErrorActionPreference = 'Stop'
$baselineName = 'lineage-24.0-20261207-nightly-odin2portal-signed.zip'
$baselineSha256 = '014ec2168d0d31f6f925d85cebce7cd4c5edcc904398b2593ab1b551e8bd382c'

function Read-DeviceProperty([string]$Name) {
    $value = @(& $adb.Source -d shell getprop $Name 2>$null)
    if ($LASTEXITCODE -ne 0) {
        throw 'Collega una sola console via USB e autorizza il debug ADB sul dispositivo.'
    }
    return ($value -join "`n").Trim()
}

try {
    if (!$NonInteractive) {
        [void](Read-Host 'Collega la Odin in Android, autorizza ADB se richiesto e premi Invio')
    }

    $adb = Get-Command adb -CommandType Application -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if (!$adb) {
        throw 'ADB non trovato. Aggiungi al PATH le Android SDK Platform-Tools ufficiali.'
    }

    $model = Read-DeviceProperty 'ro.product.model'
    if ($model -cne 'Odin2Portal') {
        throw 'Il modello esatto Odin2Portal indicato nella guida LineageOS non e stato riconosciuto.'
    }
    Write-Output 'Modello dichiarato da Android: Odin2Portal'

    $androidVersion = Read-DeviceProperty 'ro.build.version.release'
    $lineageVersion = Read-DeviceProperty 'ro.lineage.version'
    if ($androidVersion -ceq '13' -and !$lineageVersion) {
        Write-Output 'Android dichiara la versione 13. Provenienza stock e firmware ancora da verificare.'
    } else {
        Write-Output 'Android stock 13 non confermato. Nessuna operazione di installazione consentita.'
    }

    if ($DevelopmentBaseline) {
        if ($ExpectedSha256) {
            throw 'Non sovrascrivere lo SHA-256 della baseline di sviluppo.'
        }
        if (!$Package) {
            $Package = Join-Path $PSScriptRoot $baselineName
        } elseif ([IO.Path]::GetFileName($Package) -cne $baselineName) {
            throw "La baseline di sviluppo richiede il pacchetto $baselineName."
        }
        $ExpectedSha256 = $baselineSha256
    }

    if (!$Package -and !$ExpectedSha256) {
        Write-Output 'Nessun pacchetto da controllare. Flash non disponibile.'
        exit 2
    }
    if (!$Package -or $ExpectedSha256 -notmatch '\A[a-fA-F0-9]{64}\z') {
        throw 'Specifica un pacchetto e uno SHA-256 atteso di 64 cifre esadecimali.'
    }
    if (!(Test-Path -LiteralPath $Package -PathType Leaf)) {
        throw 'Pacchetto non trovato.'
    }
    $actualSha256 = (Get-FileHash -LiteralPath $Package -Algorithm SHA256).Hash
    if ($actualSha256 -ne $ExpectedSha256) {
        throw 'SHA-256 del pacchetto diverso da quello atteso.'
    }
    Write-Output 'SHA-256 corrispondente. Firma, compatibilita e possibilita di recupero non verificate.'
    Write-Output 'Flash non disponibile. Nessuna scrittura sul dispositivo.'
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 1
}

exit 0
