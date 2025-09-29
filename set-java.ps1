$SearchPaths = @(
    "C:\Program Files",
    "C:\Program Files (x86)"
)
$JavaPattern = "jdk-|jre-|java-"

function Find-JavaInstallations {
    $Installations = @()
    foreach ($Path in $SearchPaths) {
        if (Test-Path $Path) {
            $FoundPaths = Get-ChildItem -Path $Path -Directory -Recurse -ErrorAction SilentlyContinue |
                          Where-Object { $_.Name -match $JavaPattern }
            
            foreach ($Item in $FoundPaths) {
                $BinPath = Join-Path -Path $Item.FullName -ChildPath 'bin\java.exe'
                if (Test-Path $BinPath) {
                    $Installations += [PSCustomObject]@{
                        Path = $Item.FullName
                        Version = ($Item.Name -split '-')[-1]
                        Provider = $Item.Parent.Name
                    }
                }
            }
        }
    }
    return $Installations | Select-Object -Unique -Property Path, Version, Provider
}

$JavaList = Find-JavaInstallations

if (-not $JavaList) {
    Write-Error "Nenhuma instalacao Java (jdk/jre) encontrada nos caminhos de busca."
    exit 1
}

Write-Host "`n=================================================" -ForegroundColor Cyan
Write-Host "Instalacoes Java Encontradas:" -ForegroundColor Green

for ($i = 0; $i -lt $JavaList.Count; $i++) {
    $Java = $JavaList[$i]
    Write-Host "  $($i + 1)) [$($Java.Provider)] Versao: $($Java.Version) em $($Java.Path)"
}

Write-Host "=================================================" -ForegroundColor Cyan
$Choice = Read-Host "Digite o numero da versao que deseja usar (ou 0 para cancelar)"

if ([int]::TryParse($Choice, [ref]$null) -and $Choice -ge 1 -and $Choice -le $JavaList.Count) {
    $SelectedIndex = [int]$Choice - 1
    $SelectedJavaPath = $JavaList[$SelectedIndex].Path
    $JavaBinPath = Join-Path -Path $SelectedJavaPath -ChildPath 'bin'

    $env:JAVA_HOME = $SelectedJavaPath
    
    $CurrentPathItems = $env:Path -split ';' | Where-Object { $_ }
    
    $NewPathItems = @($JavaBinPath)
    
    foreach ($PathItem in $CurrentPathItems) {
        if (-not ($PathItem -match "bin$" -and $PathItem -match "jdk|jre")) {
            if ($PathItem -ne $JavaBinPath) {
                $NewPathItems += $PathItem
            }
        }
    }
    
    $env:Path = $NewPathItems -join ';'

    Write-Host "`n-------------------------------------------------" -ForegroundColor Green
    Write-Host "Java configurado com sucesso!" -ForegroundColor Green
    Write-Host "JAVA_HOME setado para: $($env:JAVA_HOME)" -ForegroundColor DarkYellow
    Write-Host "Verificando versao no terminal:" -ForegroundColor Green
    java -version
    Write-Host "-------------------------------------------------" -ForegroundColor Green
    
} elseif ($Choice -eq 0) {
    Write-Host "Operacao cancelada."
} else {
    Write-Error "Selecao invalida."
}
