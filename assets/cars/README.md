# Supra MK4 – modelo 3D externo

O jogo aceita um modelo GLB opcional neste caminho:

`assets/cars/supra_mk4.glb`

Quando esse arquivo existir, o jogo o carrega para o carro de índice 10 (Toyota Supra RZ 1998). Se o arquivo não existir ou não puder ser carregado como PackedScene, o modelo procedural atual continua sendo usado.

## Prompt para gerar o modelo 3D

Create a highly detailed, game-ready 3D vehicle model of a 1998 Toyota Supra RZ (A80 / MK4), with accurate recognizable proportions and body design. Include complete exterior: front bumper, headlights, hood, side skirts, doors, mirrors, roof, rear quarter panels, rear bumper, iconic rear wing, taillights, grille, realistic glass, detailed alloy wheels, tires, brake discs and calipers. Add a finished interior visible through the windows: dashboard, seats, steering wheel and center console. Clean topology, realistic PBR materials, separate wheel objects, no driver, no floor, no scenery, no text, no watermark. Export as GLB for the Godot engine. Set the vehicle facing Godot forward direction (-Z), centered on the ground plane, with real-world scale (approximately 4.5 meters long). Keep the model optimized for mobile games, use sensible polygon counts and 2K textures maximum.

## Importação

1. Gere e exporte o modelo em GLB.
2. Salve o arquivo com o nome exato `supra_mk4.glb`.
3. Coloque-o nesta pasta: `assets/cars/`.
4. Abra o projeto no Godot para importar o GLB.
5. Teste a escala, a orientação e o desempenho no Moto G60 antes de usar como padrão.

**Nota:** o GLB ainda precisa ser fornecido e testado. Este commit apenas prepara o carregamento opcional e mantém o modelo antigo como reserva.
