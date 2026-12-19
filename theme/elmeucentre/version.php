<?php
// Versió del tema i versió mínima de Moodle.
defined('MOODLE_INTERNAL') || die();

$plugin->component = 'theme_elmeucentre';
$plugin->version   = 2026121700;        // AAAAMMDDXX: s'ha d'apujar a cada canvi.
$plugin->requires  = 2026100500;        // Moodle 5.3.
$plugin->supported = [503, 503];
$plugin->release   = '1.0';
$plugin->maturity  = MATURITY_STABLE;
$plugin->dependencies = ['theme_boost' => 2026100500];
