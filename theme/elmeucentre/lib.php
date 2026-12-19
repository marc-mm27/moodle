<?php
// Funcions que carreguen el SCSS del tema.
defined('MOODLE_INTERNAL') || die();

/**
 * Variables SCSS que s'han de definir abans que Boost: el color del centre.
 *
 * @param theme_config $theme
 * @return string
 */
function theme_elmeucentre_get_pre_scss($theme) {
    return file_get_contents(__DIR__ . '/scss/pre.scss');
}

/**
 * Estils principals: els de Boost i, a sota, els del centre.
 *
 * @param theme_config $theme
 * @return string
 */
function theme_elmeucentre_get_main_scss_content($theme) {
    $boost = theme_config::load('boost');
    $scss = theme_boost_get_main_scss_content($boost);
    return $scss . "\n" . file_get_contents(__DIR__ . '/scss/elmeucentre.scss');
}
