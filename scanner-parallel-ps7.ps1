# --- CONFIGURAÇÃO MANUAL ---
$Rede = "10.174.25"
$Porta = 22
# ---------------------------

$Arquivo = "$env:USERPROFILE\Desktop\inventario_ps7_porta$Porta.csv"
Write-Host "Iniciando varredura paralela (PS7) na rede $Rede.1-254 na porta $Porta..." -ForegroundColor Cyan

$Resultado = 1..254 | ForEach-Object -ThrottleLimit 50 -Parallel {
    $IP = "$using:Rede.$_"
    $Porta = $using:Porta

    $TcpClient = New-Object System.Net.Sockets.TcpClient
    $Connect = $TcpClient.BeginConnect($IP, $Porta, $null, $null)
    $Wait = $Connect.AsyncWaitHandle.WaitOne(1000, $false)

    if ($Wait -and $TcpClient.Connected) {
        $TcpClient.EndConnect($Connect)
        $TcpClient.Close()
        Write-Host "[+] ${IP}: Porta $Porta ABERTA" -ForegroundColor Green
        [PSCustomObject]@{ IP = $IP; Porta = $Porta; Status = "Aberta" }
    } else {
        $TcpClient.Close()
    }
}

if ($Resultado) {
    $Resultado | Export-Csv -Path $Arquivo -NoTypeInformation -Encoding UTF8
    Write-Host "`nInventário gerado em: $Arquivo" -ForegroundColor Yellow
} else {
    Write-Host "`nNenhum ativo encontrado." -ForegroundColor Red
}