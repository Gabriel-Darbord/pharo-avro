"
I write values as JSON text: nil, booleans, numbers, strings, sequences and dictionaries. JSON has no NaN and no infinities, so I write them as the strings ""NaN"", ""Infinity"" and ""-Infinity"".

```
AvroJsonWriter print: { 'type' -> 'array'. 'items' -> 'long' } asOrderedDictionary
```

A second message puts each element on a line of its own.

```
AvroJsonWriter prettyPrint: #( 1 2.5 nil )
```
"
Class {
	#name : 'AvroJsonWriter',
	#superclass : 'Object',
	#instVars : [
		'stream',
		'indentation'
	],
	#category : 'Avro-JSON',
	#package : 'Avro',
	#tag : 'JSON'
}

{ #category : 'instance creation' }
AvroJsonWriter class >> on: aStream [

	^ self new
		  stream: aStream;
		  yourself
]

{ #category : 'printing' }
AvroJsonWriter class >> prettyPrint: aValue [
	"Answer the text with each element on a line of its own."

	^ String streamContents: [ :stream |
			  (self on: stream)
				  indentation: 0;
				  write: aValue ]
]

{ #category : 'printing' }
AvroJsonWriter class >> print: aValue [

	^ String streamContents: [ :stream | (self on: stream) write: aValue ]
]

{ #category : 'accessing' }
AvroJsonWriter >> indentation: anInteger [
	"The depth of the current line, or nil to write all on one line."

	indentation := anInteger
]

{ #category : 'writing' }
AvroJsonWriter >> newLine [

	indentation ifNil: [ ^ self ].
	stream nextPut: Character lf.
	stream next: indentation * 2 put: Character space
]

{ #category : 'accessing' }
AvroJsonWriter >> stream: aStream [

	stream := aStream
]

{ #category : 'writing' }
AvroJsonWriter >> write: aValue [
	"The values are foreign objects, so I look at what they are."

	aValue ifNil: [ ^ stream nextPutAll: 'null' ].
	aValue isString ifTrue: [ ^ self writeString: aValue ].
	aValue isNumber ifTrue: [ ^ self writeNumber: aValue ].
	aValue isDictionary ifTrue: [ ^ self writeDictionary: aValue ].
	aValue isArray ifTrue: [ ^ self writeArray: aValue ].
	aValue == true ifTrue: [ ^ stream nextPutAll: 'true' ].
	aValue == false ifTrue: [ ^ stream nextPutAll: 'false' ].
	^ AvroError signal: ('{1} has no form in JSON' format: { aValue class name })
]

{ #category : 'writing' }
AvroJsonWriter >> writeArray: anArray [

	self
		writeElements: anArray
		from: $[
		to: $]
		with: [ :each | self write: each ]
]

{ #category : 'writing' }
AvroJsonWriter >> writeDictionary: aDictionary [

	self
		writeElements: aDictionary associations
		from: ${
		to: $}
		with: [ :each |
				self writeString: each key.
				stream nextPut: $:.
				indentation ifNotNil: [ stream space ].
				self write: each value ]
]

{ #category : 'writing' }
AvroJsonWriter >> writeElements: aCollection from: open to: close with: aBlock [

	stream nextPut: open.
	aCollection ifNotEmpty: [
			indentation ifNotNil: [ indentation := indentation + 1 ].
			aCollection
				do: [ :each |
						self newLine.
						aBlock value: each ]
				separatedBy: [ stream nextPut: $, ].
			indentation ifNotNil: [ indentation := indentation - 1 ].
			self newLine ].
	stream nextPut: close
]

{ #category : 'writing' }
AvroJsonWriter >> writeEscapeOf: aCharacter [

	| code short |
	stream nextPut: $\.
	code := aCharacter asInteger.
	(aCharacter = $" or: [ aCharacter = $\ ]) ifTrue: [ ^ stream nextPut: aCharacter ].
	short := #( 8 9 10 12 13 ) indexOf: code.
	short > 0 ifTrue: [ ^ stream nextPut: ('btnfr' at: short) ].
	stream
		nextPutAll: 'u00';
		nextPutAll: (code printStringBase: 16 length: 2 padded: true) asLowercase
]

{ #category : 'writing' }
AvroJsonWriter >> writeNumber: aNumber [

	aNumber isInteger ifTrue: [ ^ aNumber printOn: stream base: 10 ].
	(aNumber isFloat and: [ aNumber isNaN or: [ aNumber isInfinite ] ]) ifFalse: [ ^ aNumber asFloat printOn: stream base: 10 ].
	self writeString: (aNumber isNaN
			 ifTrue: [ 'NaN' ]
			 ifFalse: [
					 aNumber > 0
						 ifTrue: [ 'Infinity' ]
						 ifFalse: [ '-Infinity' ] ])
]

{ #category : 'writing' }
AvroJsonWriter >> writeString: aString [

	stream nextPut: $".
	aString do: [ :char |
			(char asInteger < 32 or: [ char = $" or: [ char = $\ ] ])
				ifTrue: [ self writeEscapeOf: char ]
				ifFalse: [ stream nextPut: char ] ].
	stream nextPut: $"
]
