"
I read the JSON text of schemas and of data. I keep what other readers lose and Avro needs: an integer and a number with a fraction are not the same, a number is rounded correctly, an object keeps the order of its keys, and an error gives its line and its column.

An object becomes an OrderedDictionary, an array an Array, null nil, a number an Integer or a Float.

The text may come from a stranger. I refuse more than maximumDepth values inside each other, a number of more than 4096 characters, and a number that no Float can hold.

NaN, Infinity and -Infinity are not JSON, but Python writes them. I read them when acceptsNonFinite is true.

```
AvroJsonReader parse: '{""type"":""array"",""items"":""long""}'
```
"
Class {
	#name : 'AvroJsonReader',
	#superclass : 'Object',
	#instVars : [
		'string',
		'position',
		'size',
		'depth',
		'maximumDepth',
		'acceptsNonFinite'
	],
	#category : 'Avro-JSON',
	#package : 'Avro',
	#tag : 'JSON'
}

{ #category : 'instance creation' }
AvroJsonReader class >> on: aString [

	^ self new
		  on: aString;
		  yourself
]

{ #category : 'instance creation' }
AvroJsonReader class >> parse: aString [

	^ (self on: aString) parse
]

{ #category : 'scanning' }
AvroJsonReader >> accept: aCharacter [
	"Skip the character, and the blanks after it, if it is the next one. Say whether it was."

	(self acceptHere: aCharacter) ifFalse: [ ^ false ].
	self skipBlanks.
	^ true
]

{ #category : 'scanning' }
AvroJsonReader >> acceptHere: aCharacter [
	"Skip the character if it is the next one, and say whether it was."

	self peek = aCharacter ifFalse: [ ^ false ].
	position := position + 1.
	^ true
]

{ #category : 'accessing' }
AvroJsonReader >> acceptsNonFinite: aBoolean [

	acceptsNonFinite := aBoolean
]

{ #category : 'scanning' }
AvroJsonReader >> enter [
	"Go into an array or an object, over its first character."

	depth := depth + 1.
	depth > maximumDepth ifTrue: [ ^ self fail: ('there are more than {1} values inside each other' format: { maximumDepth }) ].
	position := position + 1.
	self skipBlanks
]

{ #category : 'scanning' }
AvroJsonReader >> expect: aCharacter [

	(self acceptHere: aCharacter) ifFalse: [
			^ self fail: (self peek ifNil: [ 'the text ends where {1} should be' format: { aCharacter printString } ] ifNotNil: [ :char |
						   '{1} was expected, not {2}' format: {
								   aCharacter printString.
								   char printString } ]) ].
	self skipBlanks
]

{ #category : 'error handling' }
AvroJsonReader >> fail: aReason [

	| line lineStart |
	line := 1.
	lineStart := 0.
	1 to: (position - 1 min: size) do: [ :i |
			(string at: i) = Character lf ifTrue: [
					line := line + 1.
					lineStart := i ] ].
	^ AvroJsonError new
		  line: line column: position - lineStart;
		  signal: aReason
]

{ #category : 'parsing' }
AvroJsonReader >> float: mantissa exponent: exponent from: start [
	"The nearest Float. The size of the result is known before the power of ten is computed, because the exponent may be a billion."

	| magnitude result |
	mantissa = 0 ifTrue: [ ^ 0.0 ].
	magnitude := mantissa numberOfDigits + exponent.
	magnitude < -330 ifTrue: [ ^ 0.0 ].
	result := magnitude > 310
		          ifTrue: [ Float infinity ]
		          ifFalse: [
				          exponent < 0
					          ifTrue: [ (mantissa / (10 raisedTo: exponent negated)) asFloat ]
					          ifFalse: [ (mantissa * (10 raisedTo: exponent)) asFloat ] ].
	result isInfinite ifTrue: [
			position := start.
			^ self fail: 'the number is too large for 64 bits' ].
	^ result
]

{ #category : 'initialization' }
AvroJsonReader >> initialize [

	super initialize.
	depth := 0.
	maximumDepth := 500.
	acceptsNonFinite := false
]

{ #category : 'scanning' }
AvroJsonReader >> isBlank: aCharacter [
	"JSON knows only these four."

	| code |
	code := aCharacter asInteger.
	^ code = 32 or: [ code = 10 or: [ code = 13 or: [ code = 9 ] ] ]
]

{ #category : 'accessing' }
AvroJsonReader >> maximumDepth: anInteger [

	maximumDepth := anInteger
]

{ #category : 'initialization' }
AvroJsonReader >> on: aString [

	string := aString.
	size := aString size.
	position := 1
]

{ #category : 'parsing' }
AvroJsonReader >> parse [
	"Answer the only value of the text."

	| value |
	self skipBlanks.
	value := self parseValue.
	self skipBlanks.
	position <= size ifTrue: [ self fail: 'there is text after the end of the value' ].
	^ value
]

{ #category : 'parsing' }
AvroJsonReader >> parseArray [

	| elements |
	self enter.
	elements := OrderedCollection new.
	(self accept: $]) ifFalse: [
			[
				elements add: self parseValue.
				self skipBlanks.
				self accept: $, ] whileTrue.
			self expect: $] ].
	depth := depth - 1.
	^ elements asArray
]

{ #category : 'parsing' }
AvroJsonReader >> parseEscape [

	| char |
	char := self peek ifNil: [ ^ self fail: 'the text ends inside a string' ].
	position := position + 1.
	('"\/' includes: char) ifTrue: [ ^ char ].
	char = $n ifTrue: [ ^ Character lf ].
	char = $t ifTrue: [ ^ Character tab ].
	char = $r ifTrue: [ ^ Character cr ].
	char = $b ifTrue: [ ^ Character backspace ].
	char = $f ifTrue: [ ^ Character newPage ].
	char = $u ifTrue: [ ^ self parseUnicodeEscape ].
	position := position - 1.
	^ self fail: ('{1} cannot follow a backslash' format: { char printString })
]

{ #category : 'parsing' }
AvroJsonReader >> parseEscapedStringFrom: start [
	"The string has an escape at my position. What comes before it, from start, has none."

	| result char |
	result := WriteStream on: (String new: position - start + 16).
	result nextPutAll: (string copyFrom: start to: position - 1).
	[ position <= size ] whileTrue: [
			char := string at: position.
			char = $" ifTrue: [
					position := position + 1.
					^ result contents ].
			char asInteger < 32 ifTrue: [ ^ self fail: 'a string cannot contain a control character' ].
			position := position + 1.
			result nextPut: (char = $\
					 ifTrue: [ self parseEscape ]
					 ifFalse: [ char ]) ].
	^ self fail: 'the text ends inside a string'
]

{ #category : 'parsing' }
AvroJsonReader >> parseFourHexDigits [

	| code |
	position + 3 <= size ifFalse: [ ^ self fail: 'the text ends inside a string' ].
	code := 0.
	4 timesRepeat: [
			| digit |
			digit := (string at: position) digitValue.
			(digit between: 0 and: 15) ifFalse: [ ^ self fail: 'four hexadecimal digits should follow \u' ].
			code := code * 16 + digit.
			position := position + 1 ].
	^ code
]

{ #category : 'parsing' }
AvroJsonReader >> parseNumber [

	| start negative mantissa fractionSize exponent isInteger |
	start := position.
	negative := self acceptHere: $-.
	(negative and: [ acceptsNonFinite and: [ self peek = $I ] ]) ifTrue: [ ^ self parseWord: 'Infinity' as: Float negativeInfinity ].
	mantissa := self scanDigits.
	(mantissa size > 1 and: [ mantissa first = $0 ]) ifTrue: [
			position := start.
			^ self fail: 'a number cannot start with a zero that more digits follow' ].
	isInteger := true.
	fractionSize := 0.
	exponent := 0.
	(self acceptHere: $.) ifTrue: [
			| fraction |
			isInteger := false.
			fraction := self scanDigits.
			fractionSize := fraction size.
			mantissa := mantissa , fraction ].
	((self acceptHere: $e) or: [ self acceptHere: $E ]) ifTrue: [
			isInteger := false.
			exponent := self scanExponent ].
	position - start > 4096 ifTrue: [
			position := start.
			^ self fail: 'the number has more than 4096 characters' ].
	mantissa := mantissa asInteger.
	isInteger ifTrue: [
			^ negative
				  ifTrue: [ mantissa negated ]
				  ifFalse: [ mantissa ] ].
	mantissa := self float: mantissa exponent: exponent - fractionSize from: start.
	^ negative
		  ifTrue: [ mantissa negated ]
		  ifFalse: [ mantissa ]
]

{ #category : 'parsing' }
AvroJsonReader >> parseObject [

	| result |
	self enter.
	result := OrderedDictionary new.
	(self accept: $}) ifFalse: [
			[
				| key |
				self peek = $" ifFalse: [ ^ self fail: 'the key of an object should be here, in double quotes' ].
				key := self parseString.
				self skipBlanks.
				self expect: $:.
				result at: key put: self parseValue.
				self skipBlanks.
				self accept: $, ] whileTrue.
			self expect: $} ].
	depth := depth - 1.
	^ result
]

{ #category : 'parsing' }
AvroJsonReader >> parseString [

	| start char |
	start := position + 1.
	position := start.
	[ position <= size ] whileTrue: [
			char := string at: position.
			char = $" ifTrue: [
					position := position + 1.
					^ string copyFrom: start to: position - 2 ].
			char = $\ ifTrue: [ ^ self parseEscapedStringFrom: start ].
			char asInteger < 32 ifTrue: [ ^ self fail: 'a string cannot contain a control character' ].
			position := position + 1 ].
	^ self fail: 'the text ends inside a string'
]

{ #category : 'parsing' }
AvroJsonReader >> parseUnicodeEscape [
	"Characters above FFFF are two escapes, a high and a low surrogate."

	| code low |
	code := self parseFourHexDigits.
	(code between: 16rD800 and: 16rDFFF) ifFalse: [ ^ Character value: code ].
	(code < 16rDC00 and: [ position < size and: [ (string at: position) = $\ and: [ (string at: position + 1) = $u ] ] ]) ifFalse: [
		^ self fail: 'half of a surrogate pair is not a character' ].
	position := position + 2.
	low := self parseFourHexDigits.
	(low between: 16rDC00 and: 16rDFFF) ifFalse: [ ^ self fail: 'half of a surrogate pair is not a character' ].
	^ Character value: code - 16rD800 << 10 + (low - 16rDC00) + 16r10000
]

{ #category : 'parsing' }
AvroJsonReader >> parseValue [

	| char |
	char := self peek ifNil: [ ^ self fail: 'the text ends where a value should be' ].
	char = $" ifTrue: [ ^ self parseString ].
	char = ${ ifTrue: [ ^ self parseObject ].
	char = $[ ifTrue: [ ^ self parseArray ].
	(char = $- or: [ char between: $0 and: $9 ]) ifTrue: [ ^ self parseNumber ].
	char = $t ifTrue: [ ^ self parseWord: 'true' as: true ].
	char = $f ifTrue: [ ^ self parseWord: 'false' as: false ].
	char = $n ifTrue: [ ^ self parseWord: 'null' as: nil ].
	acceptsNonFinite ifTrue: [
			char = $N ifTrue: [ ^ self parseWord: 'NaN' as: Float nan ].
			char = $I ifTrue: [ ^ self parseWord: 'Infinity' as: Float infinity ] ].
	^ self fail: ('a value cannot start with {1}' format: { char printString })
]

{ #category : 'parsing' }
AvroJsonReader >> parseWord: aWord as: aValue [

	| end |
	end := position + aWord size - 1.
	(end <= size and: [ (string copyFrom: position to: end) = aWord ]) ifFalse: [
		^ self fail: ('{1} was expected' format: { aWord }) ].
	position := end + 1.
	^ aValue
]

{ #category : 'scanning' }
AvroJsonReader >> peek [
	"Answer the next character, or nil at the end."

	^ position <= size ifTrue: [ string at: position ]
]

{ #category : 'scanning' }
AvroJsonReader >> scanDigits [

	| start |
	start := position.
	[ position <= size and: [ (string at: position) between: $0 and: $9 ] ] whileTrue: [ position := position + 1 ].
	position = start ifTrue: [ ^ self fail: 'a digit was expected' ].
	^ string copyFrom: start to: position - 1
]

{ #category : 'scanning' }
AvroJsonReader >> scanExponent [

	| negative digits |
	negative := self acceptHere: $-.
	negative ifFalse: [ self acceptHere: $+ ].
	digits := self scanDigits.
	digits := digits size > 4096
		          ifTrue: [ 1000000 ]
		          ifFalse: [ digits asInteger ].
	^ negative
		  ifTrue: [ digits negated ]
		  ifFalse: [ digits ]
]

{ #category : 'scanning' }
AvroJsonReader >> skipBlanks [

	[ position <= size and: [ self isBlank: (string at: position) ] ] whileTrue: [ position := position + 1 ]
]
