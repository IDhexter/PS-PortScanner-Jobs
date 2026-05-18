# PS-Network-Scanners

Coleção de scripts em PowerShell projetados para auditoria e inventário de portas TCP em redes locais (`/24`). O repositório analisa três abordagens estruturais diferentes: Runspaces, ForEach-Object Parallel e Execução Linear Estática.

---

## 📊 Comparativo Geral

| Script | Mecanismo | Velocidade Média (/24) | Compatibilidade Mínima | Consumo de Hardware |
| :--- | :--- | :--- | :--- | :--- |
| `scanner-runspaces.ps1` | [RunspaceFactory] Pool | 10 - 15 segundos | Windows PowerShell 5.1 | Otimizado (Threads leves) |
| `scanner-parallel-ps7.ps1` | ForEach-Object -Parallel | 10 - 15 segundos | PowerShell Core 7.0 | Baixo (Thread pool nativo) |
| `scanner-linear-legado.ps1` | Loop sequencial ForEach | 12 - 15 minutos | Windows PowerShell 4.0 | Insignificante |

---

## 🛠️ Detalhamento Técnico dos Scripts

### 1. `scanner-runspaces.ps1` (Arquitetura Multi-Thread Otimizada)
Este script implementa o gerenciamento manual de threads por meio da API do .NET Framework, sendo a solução ideal para alta performance no Windows PowerShell 5.1 nativo.

* **Funcionamento Interno:**
    * O script define um `RunspacePool` especificando um limite mínimo (1) e máximo (30) de instâncias concorrentes.
    * Cada IP da rede é despachado como um bloco de código independente dentro deste pool de execução.
    * Utiliza a classe `System.Net.Sockets.TcpClient` combinada com o método assíncrono `BeginConnect`.
    * O método `.AsyncWaitHandle.WaitOne(1000)` interrompe a tentativa de conexão em exatamente 1 segundo caso o host esteja offline.
* **Vantagens:**
    * Funciona nativamente em qualquer Windows sem necessidade de atualizações de software.
    * Controle rígido de concorrência: impede que a varredura derrube switches ou esgote os recursos locais de memória da máquina.
* **Desvantagens:**
    * Código complexo que exige manipulação direta de objetos .NET e descarte explícito de pipes (`.Dispose()`) para evitar vazamento de memória (*memory leak*).

### 2. `scanner-parallel-ps7.ps1` (Arquitetura de Concorrência Nativa)
Abordagem moderna que utiliza a infraestrutura de paralelismo baseada em threads introduzida a partir do PowerShell 7.

* **Funcionamento Interno:**
    * A lista de inteiros de 1 a 254 é injetada via pipeline diretamente no parâmetro `-Parallel` do cmdlet `ForEach-Object`.
    * O parâmetro `-ThrottleLimit 50` dita que o interpretador gerenciará até 50 operações simultâneas por padrão.
    * A comunicação com o escopo pai exige o uso do modificador de escopo `$using:`, necessário para ler as variáveis `$Rede` e `$Porta` dentro das threads filhas.
    * Mantém o motor .NET Sockets para controle de timeout de 1 segundo.
* **Vantagens:**
    * Sintaxe limpa, compacta e legível.
    * Gerenciamento e encerramento de threads são abstraídos e tratados automaticamente pelo motor do PowerShell Core.
* **Desvantagens:**
    * **Incompatível com o Windows PowerShell 5.1.** Falha com erro de sintaxe se executado no terminal padrão do Windows.

### 3. `scanner-linear-legado.ps1` (Arquitetura Sequencial Monotarefa)
Modelo básico estruturado em um loop linear simples. Processa um único endereço IP por vez de forma síncrona.

* **Funcionamento Interno:**
    * Utiliza o cmdlet padrão `Test-NetConnection`.
    * Para cada iteração, o sistema operacional realiza três operações obrigatórias em sequência: Resolução de nome via DNS, checagem de ICMP (Ping) e tentativa de handshake TCP.
    * Não há controle do tempo de timeout via script; o atraso é ditado pela pilha TCP/IP do Windows (média de 3 a 4 segundos por IP inexistente).
* **Vantagens:**
    * Código simples, sem lógica de concorrência ou necessidade de tratar variáveis de escopo.
* **Desvantagens:**
    * Totalmente inviável para redes corporativas. O tempo morto acumulado esperando pacotes descartados (*drop*) de hosts offline eleva o tempo de execução para mais de 10 minutos por sub-rede.

---

## 📋 Customização e Configuração

Todos os scripts possuem um bloco de parametrização estática no topo do arquivo. Altere conforme o cenário antes de executar:

```powershell
# Altere para os 3 primeiros octetos da sua rede local
$Rede = "10.174.25"

# Altere para a porta TCP alvo (Ex: 22, 80, 443, 445, 3389)
$Porta = 22
