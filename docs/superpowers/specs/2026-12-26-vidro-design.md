# Vidro (nome provisório) — desenho da v1

## Intenção
App de barra de menu para controlar brilho e cor de cada monitor separadamente, com visual liquid glass.
Projeto open source (licença MIT), não é produto.

## Dentro da v1
1. Brilho por monitor: DDC no externo, API do sistema na tela interna, escurecimento por software quando o DDC não responde.
2. Calor por monitor: cada tela com seu "Night Shift".
3. Cenas de um clique (Dia, Noite, Foco): guardam brilho e calor de todas as telas. Na v1, "Foco" é só um conjunto salvo.
4. Mesmo padrão de cor: assistente que mostra branco e cinza nas duas telas; você escolhe a referência e ajusta a outra
   (temperatura, verde/magenta, brilho) até ficarem iguais. A correção fica salva por monitor e o calor é aplicado por cima.

## Fora da v1
Agenda pelo pôr do sol, modo foco automático, teclas de brilho do teclado, calibração automática,
atualização automática, traduções além de pt-BR e inglês.

## Limites conhecidos
- O casamento de cor é visual. Sem um colorímetro não há garantia de cor exata, e painéis diferentes podem não igualar.
- O Night Shift do macOS soma com o nosso calor; o app avisa.
- DDC depende do monitor, cabo e adaptador.

## Requisitos
macOS 26 ou mais novo, Apple Silicon. Intel fica fora.

## Caminhos considerados
- A (escolhido): app novo em SwiftUI, reaproveitando do MonitorControl o código que fala com o monitor. Enxuto; teclas e preferências ficam para depois.
- B: fork completo com visual novo. Tem tudo pronto, mas herda o legado.
- C: do zero. Refaz a parte difícil sem ganho.

## Partes
- `DisplayKit` (pacote Swift, sem interface): lista monitores, DDC (adaptado de `Arm64DDC.swift`), brilho interno,
  tabela de gamma. Calor, correção de cor e escurecimento são combinados numa única tabela por monitor.
- `Store`: ajustes e cenas, identificados por monitor.
- App SwiftUI: `MenuBarExtra` em janela com `glassEffect`, cartão por monitor, cenas, assistente de cor.
- Reaplicar ajustes ao acordar e ao conectar monitor; restaurar a cor original ao sair.

## Testes
Matemática de cor, cenas e persistência com testes automáticos. DDC e aparência verificados à mão nas duas telas.
O primeiro passo da construção é provar DDC e gamma no monitor externo.

## Publicação
Repositório novo no GitHub com README, LICENSE (MIT) e o copyright do MonitorControl. Conta a confirmar antes de subir.
