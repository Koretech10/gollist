# Gollist — Équivalences Dart / PHP

Aide-mémoire pour relire le code Dart du client quand on connaît PHP. Chaque section montre un exemple en Dart, puis son équivalent en PHP 8.5, la version du serveur. Les règles d’écriture du Dart sont dans `docs/normes/client.md`, et l’organisation de `client/` dans `docs/arborescence-client.md`.

## Visibilité

Dart n’a pas de mot-clé `public`, `private` ni `protected` : un nom qui commence par `_` est privé, tous les autres sont publics.

```dart
// Dart
class Foo {
  void bar() {}   // public
  void _baz() {}  // privé
}
```

```php
// PHP
class Foo
{
    public function bar(): void {}
    private function baz(): void {}
}
```

| Dart | PHP | Remarque |
|---|---|---|
| `foo()` | `public` | Public par défaut |
| `_foo()` | `private` | Privé au **fichier**, donc à la classe avec une classe par fichier |
| — | `protected` | N’existe pas en Dart |

## Constantes

```dart
// Dart
class Foo {
  static const int maxBar = 42;             // publique
  static const String _prefix = 'foo';      // privée
  static final RegExp _pattern = RegExp(r'^\d+$'); // calculée une fois, au premier accès
}
```

```php
// PHP
class Foo
{
    public const int MAX_BAR = 42;
    private const string PREFIX = 'foo';
    // Pas d’équivalent direct de static final : une propriété statique
    // initialisée à la main.
}
```

`const` exige une valeur connue à la compilation (nombre, chaîne, objet `const`). Une valeur calculée à l’exécution s’écrit avec `final`. Les constantes Dart s’écrivent en `lowerCamelCase`, pas en `UPPER_SNAKE_CASE`.

| Dart | PHP |
|---|---|
| `static const int foo = 42;` | `public const int FOO = 42;` |
| `static const int _foo = 42;` | `private const int FOO = 42;` |
| `static final Bar _bar = Bar();` | *(pas d’équivalent direct)* : valeur calculée une seule fois, au premier accès |
| `const String foo = 'bar';` (variable locale) | *(pas d’équivalent)* |

## Propriétés

```dart
// Dart
class Foo {
  final int bar;          // publique, non modifiable
  final Baz _baz;         // privée, non modifiable
  int _counter = 0;       // privée, modifiable
  int? qux;               // nullable, vaut null par défaut
  static int _total = 0;  // statique

  int get doubledBar => bar * 2; // getter calculé, interdit dans le projet
}
```

```php
// PHP
class Foo
{
    public readonly int $bar;
    private readonly Baz $baz;
    private int $counter = 0;
    public ?int $qux = null;
    private static int $total = 0;

    public function getDoubledBar(): int
    {
        return $this->bar * 2;
    }
}
```

| Dart | PHP |
|---|---|
| `final Bar _bar;` | `private readonly Bar $bar;` |
| `final int foo;` | `public readonly int $foo;` |
| `int _foo = 0;` | `private int $foo = 0;` |
| `Bar _bar;` (non nullable, initialisée dans le constructeur) | `private Bar $bar;` |
| `int? foo;` | `public ?int $foo = null;` |
| `static int _foo = 0;` | `private static int $foo = 0;` |
| `int get foo => _bar.baz;` (getter calculé, lu `object.foo`) | `public function getFoo(): int` (lu `$object->getFoo()`) |

Le projet n’utilise pas de getter calculé : comme en PHP, il écrit une méthode `int getFoo()` (`docs/normes/client.md` §2). Seuls les getters imposés par le SDK ou une bibliothèque, comme `hashCode`, restent des getters.

## Constructeur et promotion de propriété

En PHP, la promotion **déclare** la propriété. En Dart, `this.x` ne fait que **remplir** une propriété déclarée à part dans la classe.

```dart
// Dart
class Foo {
  Foo({required this.bar, required this._baz, this.qux = 0});

  final int bar;
  final Baz _baz;
  final int qux;
}

final Foo foo = Foo(bar: 1, baz: Baz()); // pas de new, et baz: sans le _
```

```php
// PHP
class Foo
{
    public function __construct(
        public readonly int $bar,
        private readonly Baz $baz,
        public readonly int $qux = 0,
    ) {}
}

$foo = new Foo(bar: 1, baz: new Baz());
```

Les paramètres entre `{ }` sont **nommés** : obligatoires à l’appel s’ils portent `required`, facultatifs sinon. En PHP, tout paramètre peut être nommé, sans obligation. Sans accolades, les paramètres sont positionnels, comme en PHP :

```dart
// Dart
Foo(this.bar);  // appelé Foo(1)
```

### Liste d’initialisation

Ce qui suit `:` s’exécute avant le corps du constructeur, pour initialiser une propriété `final` à partir des paramètres.

```dart
// Dart
class Foo {
  Foo({required int start}) : _bar = Bar(start);

  final Bar _bar;
}
```

```php
// PHP
class Foo
{
    private readonly Bar $bar;

    public function __construct(int $start)
    {
        $this->bar = new Bar($start);
    }
}
```

### Constructeur nommé

```dart
// Dart
class Foo {
  Foo({required this.bar});

  factory Foo.fromString(String text) {
    return Foo(bar: int.parse(text));
  }

  final int bar;
}

final Foo foo = Foo.fromString('42');
```

```php
// PHP
class Foo
{
    public function __construct(public readonly int $bar) {}

    public static function fromString(string $text): self
    {
        return new self((int) $text);
    }
}

$foo = Foo::fromString('42');
```

Un constructeur `const` (`const Foo();`) construit l’objet à la compilation : il n’a pas d’équivalent en PHP.

| Dart | PHP |
|---|---|
| `final Bar _bar;`<br>`Foo({required this._bar});` | `public function __construct(private readonly Bar $bar) {}` |
| `final int baz;`<br>`Foo({required this.baz});` | `public function __construct(public readonly int $baz) {}` |
| `Foo(this.baz);` (paramètre positionnel) | idem, appelé `new Foo(42)` |
| `{required int baz}` (paramètre nommé obligatoire) | `int $baz`, appelé `baz: 42` |
| `{int baz = 0}` (paramètre nommé facultatif) | `int $baz = 0` |
| `Foo() : _bar = Bar();` (liste d’initialisation) | affectation au début du corps du constructeur |
| `factory Foo.fromBar(Bar bar)` (constructeur nommé) | `public static function fromBar(Bar $bar): self` |
| `const Foo();` (constructeur `const`) | *(pas d’équivalent)* : instance construite à la compilation |
| `Foo(bar: myBar)` (appel, sans `new`) | `new Foo(bar: $myBar)` |

## Méthodes et fonctions

```dart
// Dart
class Foo {
  String bar() {
    return 'bar';
  }

  void _baz() {}

  static int qux(int value) {
    return value * 2;
  }

  int quux() => qux(21); // corps réduit à une expression

  @override
  String toString() {
    return 'Foo';
  }
}

int corge(int value) {  // fonction hors classe
  if (value < 0) {
    throw StateError('Valeur négative');
  }

  return value;
}
```

```php
// PHP
class Foo
{
    public function bar(): string
    {
        return 'bar';
    }

    private function baz(): void {}

    public static function qux(int $value): int
    {
        return $value * 2;
    }

    public function quux(): int
    {
        return self::qux(21);
    }

    #[\Override]
    public function __toString(): string
    {
        return 'Foo';
    }
}

function corge(int $value): int
{
    if ($value < 0) {
        throw new \LogicException('Valeur négative');
    }

    return $value;
}
```

L’appel d’une méthode statique s’écrit avec un point : `Foo.qux(21)` en Dart, `Foo::qux(21)` en PHP.

| Dart | PHP |
|---|---|
| `String foo() { … }` | `public function foo(): string { … }` |
| `void _foo() { … }` | `private function foo(): void { … }` |
| `static int foo(int bar) { … }` | `public static function foo(int $bar): int { … }` |
| `int foo() => _bar.baz;` (corps à une expression) | `fn` pour une closure, `{ return …; }` pour une méthode |
| `@override` | `#[\Override]` (PHP 8.3+) |
| `throw StateError('…');` | `throw new \LogicException('…');` |
| `int foo(int bar) { … }` (fonction hors classe) | `function foo(int $bar): int { … }` |

## Classes et interfaces

```dart
// Dart
abstract interface class Foo {
  void bar();
}

class Baz implements Foo {
  @override
  void bar() {}
}

class Qux implements Comparable<Qux> {
  @override
  int compareTo(Qux other) {
    return 0;
  }
}
```

```php
// PHP
interface FooInterface
{
    public function bar(): void;
}

class Baz implements FooInterface
{
    public function bar(): void {}
}

/** @implements Comparable<Qux> */ // pas de génériques en PHP : PHPDoc seulement
class Qux
{
    public function compareTo(Qux $other): int
    {
        return 0;
    }
}
```

Une `sealed class` déclare une famille fermée de sous-classes : un `switch` sur cette famille doit traiter chaque cas, sinon le code ne compile pas. PHP n’a pas d’équivalent.

| Dart | PHP |
|---|---|
| `abstract interface class Foo { void bar(); }` | `interface FooInterface { public function bar(): void; }` |
| `class Bar implements Foo` | `class Bar implements FooInterface` |
| `class Foo implements Comparable<Foo>` | `class Foo` + PHPDoc `@implements` (pas de génériques en PHP) |
| `abstract class Foo` | `abstract class Foo` |
| `sealed class Foo` | *(pas d’équivalent)* : famille fermée, que `switch` vérifie de façon exhaustive |

## Égalité entre objets

Par défaut, `==` compare l’**identité** des objets : il n’est vrai que pour le même objet en mémoire, comme `===` en PHP. En Dart, `a == b` est un appel de méthode (`a.==(b)`) : une classe peut le redéfinir pour comparer ses objets par leur **valeur**. Elle redéfinit alors aussi `hashCode`.

```dart
// Dart
class Foo {
  Foo({required this.bar});

  final int bar;

  @override
  bool operator ==(Object other) {
    return other is Foo && other.bar == bar; // is ≈ instanceof
  }

  @override
  int get hashCode {
    return bar.hashCode;
  }
}

Foo(bar: 1) == Foo(bar: 1); // true grâce à la redéfinition, false sans elle
```

```php
// PHP
class Foo
{
    public function __construct(public readonly int $bar) {}

    // == ne se redéfinit pas en PHP : une méthode explicite le remplace.
    public function equals(mixed $other): bool
    {
        return $other instanceof Foo && $other->bar === $this->bar;
    }
}

new Foo(1) == new Foo(1);         // true : == compare les propriétés
new Foo(1) === new Foo(1);        // false : === compare l’identité
(new Foo(1))->equals(new Foo(1)); // true
```

Deux objets égaux selon `==` doivent avoir le même `hashCode`, sinon un `Set` ou une `Map` les range à deux endroits différents. On calcule donc les deux sur les mêmes propriétés. PHP n’a pas d’équivalent : ses tableaux associatifs n’acceptent pas d’objets comme clés.

| Dart | PHP |
|---|---|
| `==` par défaut (identité) | `===` |
| `==` redéfini (valeur) | `==` sur des objets, ou une méthode `equals()` |
| `bool operator ==(Object other)` | *(pas d’équivalent : `==` ne se redéfinit pas)* |
| `other is Foo` | `$other instanceof Foo` |
| `int get hashCode` | *(pas d’équivalent)* |
| `identical(a, b)` (identité, même si `==` est redéfini) | `$a === $b` |

## Variables locales

```dart
// Dart
final int foo = 42;  // ne peut plus changer
int bar = 0;         // modifiable
bar++;
```

```php
// PHP
$foo = 42; // toujours modifiable en PHP
$bar = 0;
$bar++;
```

| Dart | PHP |
|---|---|
| `final int foo = 42;` | `$foo = 42;` (toujours modifiable) |
| `int foo = 0;` | `$foo = 0;` |
| `final foo = 42;` (type déduit) | `$foo = 42;` |
