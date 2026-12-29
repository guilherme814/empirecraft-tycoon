# Testes

Unitários (domain/simulation), integração (application) e smoke tests de cena. Executar: godot --headless --script res://tests/run_tests.gd

## Testes de toque (`tests/touch/`)

Montam o jogo de verdade e injetam `InputEventScreenTouch` / `InputEventScreenDrag`, na escala do Xiaomi 12 (2400×1080, 1411×635 lógicos). Precisam de janela real, então rodam sob `xvfb` (o modo `--headless` ignora o tamanho da janela):

```
xvfb-run -a -s "-screen 0 2400x1080x24" godot --rendering-driver opengl3 --path . --resolution 2400x1080 --script res://tests/touch/touch_flow.gd
xvfb-run -a -s "-screen 0 2400x1080x24" godot --rendering-driver opengl3 --path . --resolution 2400x1080 --script res://tests/touch/touch_menu.gd
```

`TouchRig` tem as ferramentas (tocar, arrastar, auditar controles que engolem o arraste, medir alvos de toque). `TOUCH_SHOT=/caminho/prefixo` salva uma captura depois do arraste.
