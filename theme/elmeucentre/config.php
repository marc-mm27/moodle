<?php
// Configuració del tema: qui és el pare i quins estils s'hi afegeixen.
defined('MOODLE_INTERNAL') || die();

require_once(__DIR__ . '/lib.php');

$THEME->name = 'elmeucentre';
$THEME->parents = ['boost'];            // Tot el que no es defineix aquí s'hereta de Boost.
$THEME->sheets = [];
$THEME->editor_sheets = [];
$THEME->usefallback = true;

// Estils: primer les variables (color), després Boost i al final les regles pròpies.
$THEME->prescsscallback = 'theme_elmeucentre_get_pre_scss';
$THEME->scss = function($theme) {
    return theme_elmeucentre_get_main_scss_content($theme);
};

// Permet sobreescriure plantilles i funcions de presentació.
$THEME->rendererfactory = 'theme_overridden_renderer_factory';

// Opcions que Boost defineix al seu config.php i que no s'hereten soles.
$THEME->requiredblocks = '';
$THEME->addblockposition = BLOCK_ADDBLOCK_POSITION_FLATNAV;
$THEME->iconsystem = \core\output\icon_system::FONTAWESOME;
$THEME->haseditswitch = true;
$THEME->usescourseindex = true;
$THEME->activityheaderconfig = ['notitle' => true];
