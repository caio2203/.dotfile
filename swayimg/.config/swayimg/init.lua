-- Gerado por ~/dotfiles/theme/render.sh a partir de palette.env. Não edite aqui.
-- Visualizador de imagens: fundo preto, texto retrô, galeria com seleção de borda 1px.
-- Só sobrescreve o visual; atalhos ficam os padrões (doc: /usr/share/swayimg/example.lua).

swayimg.decoration = false -- o Hyprland já desenha a borda de 1px

swayimg.text.font = "ChicagoFLF"
swayimg.text.size = 16
swayimg.text.color = 0xffe6e6e6
swayimg.text.background = 0x00000000
swayimg.text.shadow = 0x00000000

swayimg.viewer.set_window_background(0xff000000)
swayimg.viewer.mark_color = 0xffff5f5f
swayimg.slideshow.set_window_background(0xff000000)

swayimg.gallery.window_color = 0xff000000
swayimg.gallery.unselected_color = 0xff000000
swayimg.gallery.selected_color = 0xff000000
swayimg.gallery.border_color = 0xffe6e6e6
swayimg.gallery.border_size = 1
swayimg.gallery.padding_size = 8
swayimg.gallery.selected_scale = 1.0
