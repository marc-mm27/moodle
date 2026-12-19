<?php
// Fa servir el logo del tema (pix/logo.svg) a la barra superior i a la pàgina d'entrada.

namespace theme_elmeucentre\output;

/**
 * Hereta tot el comportament de Boost i només canvia el logo.
 */
class core_renderer extends \theme_boost\output\core_renderer {

    /**
     * Logo gran (pàgina d'entrada). Si l'administrador n'ha pujat un, té prioritat.
     */
    public function get_logo_url($maxwidth = null, $maxheight = 200) {
        return parent::get_logo_url($maxwidth, $maxheight) ?: $this->image_url('logo', 'theme');
    }

    /**
     * Logo petit (barra superior). Si l'administrador n'ha pujat un, té prioritat.
     */
    public function get_compact_logo_url($maxwidth = 300, $maxheight = 300) {
        return parent::get_compact_logo_url($maxwidth, $maxheight) ?: $this->image_url('logo', 'theme');
    }
}
