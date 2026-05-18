# --- CONFIGURAÇÃO MANUAL ---
$Rede = "10.174.25"
$Porta = 22
# ---------------------------

$Arquivo = "$env:USERPROFILE\Desktop\inventario_linear_porta$Porta.csv"
Write-Host "Iniciando varredura linear lenta na rede $Rede.1-254 na porta $Porta..." -ForegroundColor Cyan
$Resultado = @()

foreach ($i in 1..254) {
    $IP = "$Rede.$i"
    Write-Host "Testando $IP..." -ForegroundColor DarkGray

    $Teste = Test-NetConnection -ComputerName $IP -Port $Porta -InformationLevel Quiet -WarningAction SilentlyContinue
    if ($Teste -eq $true) {
        Write-Host "[+] $IP porta $Porta ABERTA" -ForegroundColor Green
        $Resultado += [PSCustomObject]@{ IP = $IP; Porta = $Porta; Status = "Aberta" }
    }
}

if ($Resultado) {
    $Resultado | Export-Csv -Path $Arquivo -NoTypeInformation -Encoding UTF8
    Write-Host "`nInventário gerado em: $Arquivo" -ForegroundColor Yellow
} else {
    Write-Host "`nNenhum ativo encontrado." -ForegroundColor Red
}