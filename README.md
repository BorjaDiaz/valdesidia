# Valdesidia

FPS satírico ambientado en España, hecho en Godot.

En Valdesidia los jabalíes se han hartado: han tomado el pueblo, se han llevado al alcalde y al de la guaga del colegio y piden la independencia. Cuatro niños van a por ellos.

## Jugar al prototipo

Hace falta Godot 4.8. Importa `project.godot` y pulsa F5. El recorrido va de la parada del autobús al bar Manolo.

| Acción | Teclado y ratón | Mando |
| --- | --- | --- |
| Moverse y mirar | WASD y ratón | Sticks |
| Disparar / apuntar | Clic izquierdo / derecho | Gatillo derecho / izquierdo |
| Saltar / correr | Espacio / Mayús | A / pulsar stick izquierdo |
| Cambiar de arma | 1 a 0 o rueda | LB y RB |
| Alternar disparo normal y secundario | Q | Y |
| Pausa | Esc | Start |

La velocidad, el salto y las armas se ajustan al principio de `juego/jugador.gd`; los pavos, en `juego/enemigo_pavo.gd`; el jabalí que embiste, en `juego/enemigo_jabali.gd` y su dibujo en `modelos/jabali_64.gd` (de él salen `jabato_64.gd`, `aduanero_64.gd` y `jefe_jabali_64.gd`); el jabato, en `juego/enemigo_jabato.gd`; el aduanero, en `juego/enemigo_aduanero.gd` y sus sellos en `juego/sello.gd`; las pacas que ruedan, en `juego/rulo.gd`; el balón, en `juego/balon.gd` y su patada en `juego/pierna_balon.gd`; el desatascador, en `juego/desatascador.gd` y su lanzador en `juego/lanza_desatascadores.gd`; las croquetas, en `juego/croqueta.gd` y `juego/estallido.gd`, y el tupper en `juego/mano_tupper.gd`; el radiocasete, en `juego/radiocasete.gd` y `juego/mano_radio.gd`, y el baile de los enemigos en `juego/baile.gd`; la gallina, en `juego/mano_gallina.gd`, sus huevos en `juego/huevo.gd` y su dibujo en `juego/gallina.gd`; el bazuca de vacas, en `juego/bazuca_vacas.gd`, `juego/vaca_misil.gd` y `juego/vaca_volando.gd`; el muñeco del abuelo, en `juego/muneco_abuelo.gd` y su mano en `juego/mano_muneco.gd`; el abuelo de la siesta en `juego/abuelo_siesta.gd` y su dibujo en `juego/abuelo.gd`, y la nube en `juego/nube_pedo.gd`; la churrera, en `juego/churrera.gd`, sus churros en `juego/churro.gd` y el chocolate en `juego/chocolate.gd`; la Pupamatic, en `juego/lanzadardos.gd`, sus dardos en `juego/dardo.gd`, el supositorio en `juego/supositorio.gd` y los empujones en `juego/empujon.gd`; el arma experimental, en `juego/arma_experimental.gd`, sus ratas en `juego/rata.gd` y cómo se comen a quien rematan en `juego/festin_ratas.gd`, el tartazo contra la pared en `juego/tartazo.gd`, los rayos en `juego/rayo.gd` y su estela en `juego/estela_rayo.gd`, y lo que hacen en `juego/experimento.gd` (el botijo roto, en `juego/cacho.gd`); la mano y sus animaciones, en el nodo `VistaArma` de `juego/vista_arma.tscn`; el recorrido y los diálogos, en `juego/calle_mayor.gd`.

## Carpetas

- `juego/`: el prototipo. El escenario son cajas grises a propósito.
- `pruebas/`: un bot que recorre el nivel. Uso: `godot --headless --path . --fixed-fps 60 res://pruebas/bot.tscn`.
- `juego/camino.tscn`: mapa 1, de la parada de la guaga a la entrada del pueblo. Ábrela y pulsa F6. Enemigos, objetos y diálogos, en las listas del principio de `camino.gd`; lo común a todos los mapas, en `mapa.gd`.
- `juego/fase1.tscn`: mapa 1, fase 1 entera y jugable: pueblo, feria con tres oleadas, campo, barranco y aduana. Ábrela y pulsa F6. Calles, casas y camino están en las listas del principio de `fase1.gd`, en metros sobre el plano; los enemigos, en `_poner_encuentros()` y las funciones de debajo; armas y croquetas, en `_poner_objetos()`. Cada pelea es un `Encuentro` (`juego/encuentro.gd`): oleadas, persianas y punto de reaparición.
- `pruebas/campo_pruebas.tscn`: campo de pruebas con los modelos y las armas en fila y munición infinita. Ábrela en Godot y pulsa F6. Para añadir un modelo o un arma, edita las listas del principio de `campo_pruebas.gd`.
- `modelos/`: los tres modelos definitivos, generados por código. No se modifican.
- `docs/capturas/`: capturas de los modelos en Godot.

## Estado

Prototipo de la calle Mayor en cajas grises, para comprobar si moverse y disparar divierte.

## Sonidos

Todo se genera por código salvo estas grabaciones libres (CC0 o dominio público):

- `sonidos/bote_*.wav`, `patada_*.wav` y `patadon_*.wav`: recortes y mezclas de "Bouncy Ball 1", "2" y "3", del paquete Retail Therapy de Benjamin Burnes ([abstractionmusic.com](https://abstractionmusic.com)), sacado de [free-sfx-library](https://github.com/Robj1925/free-sfx-library).
- `sonidos/chorro_*.wav`: recortes de [Liquid flowing over the soil](https://bigsoundbank.com/liquid-flowing-over-the-soil-s0563.html), de Joseph Sardin (BigSoundBank).
- `sonidos/tapon_*.wav`, `ventosa_*.wav` y `despegar_1.wav`: mezclas de "Champagne cork pop", "Party popper pop with air rush", "Pop lip cork" y "Clean mouth pop", de [soundkit](https://github.com/soundza/soundkit) (Soundza), y "Slap", de [plopsnd](https://github.com/plopgrizzly/plopsnd) (Plop Grizzly), sacados de free-sfx-library.
- `sonidos/crujido_*.wav`, `punado_1.wav`, `prender_1.wav`, `lanzar_ardiendo_1.wav`, `estallido_*.wav` y `hurgar_1.wav`: mezclas de grabaciones de lavender-cc0-sounds, sacadas de free-sfx-library: madera que se parte (100 CC0 wood metal SFX), un melón (Micro Pack de CaptSubtle y Ben Burnes), barro (25 CC0 mud SFX), fuego (80 CC0 RPG SFX), cañón y petardos (25 CC0 bang SFX), "Crunch" (LQ_interface), silbidos (Organic Wooshes) y un bote de pastillas (Pill Bottles, de Ben Burnes).
- `sonidos/tecla_1.wav`: hecho por ordenador para el juego.
- `sonidos/pasodoble_1.wav`, `verbena_1.wav` y `cinta_1.wav`: trozos de [El Toro Francisco](https://pixabay.com/music/video-games-el-toro-francisco-bullfight-matador-instrumental-trumpets-latin-219772/), de melodyayresgriffiths (licencia de Pixabay), con los oles de [Bullfight Crowd Ole](https://freesound.org/people/craigsmith/sounds/438434/), de Craig Smith (CC0). Van a 120 golpes por minuto, el compás que siguen los enemigos al bailar (`GOLPE` en `juego/baile.gd`); para poner otra canción, cambia el archivo y ajusta ese valor.
- `sonidos/pelea_1.wav`: otro trozo de El Toro Francisco, para las peleas con oleadas.
- `sonidos/persiana_*.wav`, `sello_1.wav`, `silbato_1.wav` y `ambiente_1.wav`: recortes de [Rolling shutter](https://freesound.org/people/Areti18/sounds/394947/), de Areti18 (con un balonazo de los de arriba en el golpe); [traditional stamp](https://freesound.org/people/I.fekry/sounds/470710/), de I.fekry; [metal whistle](https://freesound.org/people/strongbot/sounds/568995/), de strongbot, y [Birds Ambience](https://freesound.org/people/WavJunction.com/sounds/456766/), de WavJunction.com (todos CC0).
- `sonidos/rodar_1.wav`: hecho por ordenador para el juego.
- `sonidos/poner_*.wav`, `poner_fuerte_*.wav`, `cloqueo_*.wav`, `grito_gallina_*.wav` y `huevo_*.wav`: recortes y mezclas de [Chicken Single Alarm Call](https://freesound.org/people/Rudmer_Rotteveel/sounds/316920/), de Rudmer_Rotteveel; [Chicken clucking](https://freesound.org/people/Breviceps/sounds/456803/), de Breviceps; [Egg cracking](https://freesound.org/people/FngerSounds/sounds/250133/), de FngerSounds; [Egg crack and pulp](https://freesound.org/people/xenognosis/sounds/137238/), de xenognosis (todos CC0), y dos pedos de "Two Prayers to the Wind Goddess", de lavender-cc0-sounds, con el tapón del desatascador.
- `sonidos/mugido_*.wav`, `vaca_misil_1.wav`, `bazucazo_*.wav`, `estallido_vaca_*.wav` y `encasquetar_*.wav`: [Cow - Moo 1](https://freesound.org/people/JarredGibb/sounds/233130/) y [Cow - Moo 4](https://freesound.org/people/JarredGibb/sounds/233127/), de Jarred Gibb (CC0), mezclados con los estallidos, los tapones, las ventosas y los balonazos de arriba.
- `sonidos/pedorron_*.wav` y `pedito_*.wav`: los dos pedos de "Two Prayers to the Wind Goddess" de arriba, más graves o más agudos, con un cañonazo de 25 CC0 bang SFX. Sacados de lavender-cc0-sounds.
- `sonidos/jabali_*.wav`, `golpe_jabali_*.wav`, `muerte_jabali_*.wav`, `bufido_1.wav` y `embestida_1.wav`: recortes de [Angry Pig Oinking](https://freesound.org/people/Jofae/sounds/352698/), de Jofae; [Pig Squealing](https://freesound.org/people/TheAcidRomance/sounds/260640/), de TheAcidRomance; [Pig Scream Loud Oink](https://freesound.org/people/gibarroule/sounds/365141/), de gibarroule, y Pig Snort [5](https://freesound.org/people/JarredGibb/sounds/233162/) y [8](https://freesound.org/people/JarredGibb/sounds/233159/), de Jarred Gibb (todos CC0).
- `sonidos/ronquido_*.wav`, `queja_*.wav` y `apreton_*.wav`: recortes de [Big Snore](https://freesound.org/people/bsmacbride/sounds/108517/), de bsmacbride; [Old Men Moan](https://freesound.org/people/cmilo1269/sounds/491944/), de cmilo1269, y [Man grunt, struggling](https://freesound.org/people/Yu_De/sounds/445009/), de Yu_De (todos CC0).
- `sonidos/churro_*.wav`, `churro_da_*.wav`, `quemar_*.wav` y `llenar_1.wav`: mezclas del barro, el fuego, el silbido, el martillazo y el "Crunch" de lavender-cc0-sounds de arriba. `chocolate_1.wav`: el chorro de BigSoundBank de arriba, más grave y en bucle.
- `sonidos/dardo_*.wav`, `dardo_da_*.wav`, `misil_1.wav`, `misil_da_*.wav` y `cargar_dardos_1.wav`: mezclas de los taponazos, ventosas y patadas de arriba con el silbido y el martillazo de lavender-cc0-sounds.
- `sonidos/rata_*.wav`, `mordisco_*.wav`, `rafaga_ratas_*.wav`, `estampar_*.wav`, `festin_1.wav`, `eructo_1.wav`, `huesos_1.wav`, `castaneteo_1.wav`, `rayo_*.wav`, `botijo_1.wav`, `romper_barro_*.wav`, `pisoton_1.wav`, `encoger_1.wav`, `ruleta_1.wav` y `premio_1.wav`: mezclas de [Mouse Squeaks](https://freesound.org/people/shyguy014/sounds/463789/), [Clay Pottery Drop ’n’ Break](https://freesound.org/people/Kinoton/sounds/399080/) y [Electric Zap Light](https://freesound.org/people/Wakerone/sounds/393823/) (Freesound, CC0) con las de lavender-cc0-sounds.
