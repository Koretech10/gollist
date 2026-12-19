<?php

declare(strict_types=1);

// Style du serveur : @Symfony, plus les règles de docs/normes/server.md §1.

$projectDirectory = \dirname(__DIR__, 2);

$finder = (new PhpCsFixer\Finder())
    ->in($projectDirectory)
    ->exclude('var')
    ->notPath([
        // Fichiers générés par Symfony et ses recettes.
        'config/bundles.php',
        'config/reference.php',
    ])
;

return (new PhpCsFixer\Config())
    ->setRiskyAllowed(true)
    ->setRules([
        '@Symfony' => true,
        '@Symfony:risky' => true,
        'declare_strict_types' => true,
        // Comparaisons Yoda : null === $value.
        'yoda_style' => ['equal' => true, 'identical' => true, 'less_and_greater' => null],
        // Fonctions natives préfixées d’un antislash : \sprintf().
        'native_function_invocation' => ['include' => ['@all'], 'scope' => 'all', 'strict' => true],
        'trailing_comma_in_multiline' => [
            'elements' => ['arguments', 'array_destructuring', 'arrays', 'match', 'parameters'],
        ],
        'nullable_type_declaration' => ['syntax' => 'question_mark'],
        'no_useless_else' => true,
        'no_superfluous_elseif' => true,
        // Cast PHPDoc avant un retour non typé par Doctrine : /** @var ?Item */.
        'phpdoc_to_comment' => ['allow_before_return_statement' => true],
        // QueryBuilder chaîné : « ; » seul sur la dernière ligne.
        'multiline_whitespace_before_semicolons' => ['strategy' => 'new_line_for_chained_calls'],
        'php_unit_test_case_static_method_calls' => ['call_type' => 'self'],
    ])
    ->setFinder($finder)
    ->setCacheFile($projectDirectory.'/var/cache/php-cs-fixer.cache')
;
