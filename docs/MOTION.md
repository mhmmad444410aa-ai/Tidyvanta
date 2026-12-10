# Motion integration
Selected upstream code and adaptations, not full plugins:
- EasyTransition https://github.com/IUXGames/EasyTransition/tree/653fb68324b4150580de84055dfd229bd6d4e6ca : transition.gdshader, fade/circle only; adapted to remove screen read and blur.
- Tweens2D https://github.com/Baukereg/godot-tweens-2d/tree/f91492ec511f9239241c1aa957a256597a66bf88 : exact add_appear and add_pulse functions from files/tweens_2d.gd.
- Juicee https://github.com/oxinosa/juicee/tree/b9a1c186e23bedf08c53d4721285d802642e56ba : confetti_effect.gd adapted into a standalone one-shot effect, bounded to 28 particles.
MIT notices are included under addons/tidy_motion/licenses. No network required at runtime, no music, no editor plugin or autoload required.
Target 60 FPS; measured on-device FPS is not established by software-rendered CI. Board rules and level data unchanged.
