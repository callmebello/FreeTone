# Free Tone

<img src="Resources/AppIcon.png" width="128" alt="Ícone do Free Tone">

Brilho, calor e o mesmo tom em todos os seus monitores. Um app de barra de menu para macOS, em liquid glass, grátis e open source.

*English: per-display brightness, warmth and color matching for macOS, in a Liquid Glass menu bar app.*

## O que faz
- **Brilho por monitor.** Usa o controle do sistema na tela interna, DDC no externo e, se o monitor não responder, escurece por software.
- **Calor por monitor.** Um "Night Shift" separado para cada tela.
- **Horário.** Liga um modo noturno (calor e escurecimento) entre dois horários.
- **Igualar cores.** Mostra branco e cinza nas duas telas para você aproximar uma da outra. Fica em Ajustes.

## Requisitos
macOS 26 ou mais novo, Apple Silicon.

## Compilar
```bash
git clone https://github.com/callmebello/FreeTone.git
cd FreeTone
Scripts/build-app.sh
open "dist/Free Tone.app"
```
Precisa do Xcode 26. Testes: `swift test`.

## Limites conhecidos
- Igualar cores é no olho; sem colorímetro não há cor exata.
- O Night Shift do macOS soma com o calor do app.
- DDC depende do monitor, cabo e adaptador.
- Não use junto com outro app que mexa no gamma (MonitorControl, f.lux): um sobrescreve o outro.
- Dois monitores iguais sem número de série compartilham os ajustes.
- Usa APIs privadas da Apple, então pode quebrar em versões novas do macOS e não serve para a App Store.

## Créditos
O código de DDC vem do [MonitorControl](https://github.com/MonitorControl/MonitorControl) (MIT).

## Licença
MIT. Veja [LICENSE](LICENSE).
