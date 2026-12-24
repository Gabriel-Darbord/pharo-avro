"
I run the 35 cases of schema-tests.txt, which Avro shares between its implementations.
"
Class {
	#name : 'AvroSharedSchemaTest',
	#superclass : 'TestCase',
	#category : 'Avro-Tests-Schemas',
	#package : 'Avro-Tests',
	#tag : 'Schemas'
}

{ #category : 'helpers' }
AvroSharedSchemaTest >> cases [
	"Each case begins with a line such as '// 012'. A part of it follows its name on the same line, or on the next lines up to a line that is the name alone."

	| cases lines |
	cases := OrderedCollection new.
	lines := (AvroRepository textAt: #( 'avro-1.12.2' 'schema-tests.txt' )) lines readStream.
	[ lines atEnd ] whileFalse: [
			| line |
			line := lines next.
			((line beginsWith: '// ') and: [ line size = 6 and: [ (line last: 3) allSatisfy: [ :each | each isDigit ] ] ]) ifTrue: [
				cases add: (Dictionary with: 'number' -> (line last: 3)) ].
			(line beginsWith: '<<') ifTrue: [ self readPart: (line allButFirst: 2) from: lines into: cases last ] ].
	^ cases
]

{ #category : 'helpers' }
AvroSharedSchemaTest >> readPart: aLine from: lines into: aDictionary [

	| name line |
	name := aLine copyUpTo: Character space.
	name size < aLine size ifTrue: [ ^ aDictionary at: name put: (aLine allButFirst: name size + 1) ].
	aDictionary at: name put: (String streamContents: [ :stream |
				 [ (line := lines next) = name ] whileFalse: [
						 stream
							 nextPutAll: line;
							 lf ] ])
]

{ #category : 'tests' }
AvroSharedSchemaTest >> testCanonicalFormOfCanonicalFormIsTheSame [

	self cases do: [ :each |
			| canonical |
			canonical := each at: 'canonical'.
			self assert: (AvroSchema fromString: canonical) canonicalForm equals: canonical ]
]

{ #category : 'tests' }
AvroSharedSchemaTest >> testCanonicalForms [
	"There are 35 cases, but the file has turned one off. testNumberThatBeginsWithZero is about that one."

	| cases |
	cases := self cases.
	self assert: cases size equals: 34.
	cases do: [ :each |
			self
				assert: (each at: 'number') -> (AvroSchema fromString: (each at: 'INPUT')) canonicalForm
				equals: (each at: 'number') -> (each at: 'canonical') ]
]

{ #category : 'tests' }
AvroSharedSchemaTest >> testFingerprints [

	| cases |
	cases := self cases select: [ :each | each includesKey: 'fingerprint' ].
	self assert: cases size equals: 26.
	cases do: [ :each |
			self
				assert: (each at: 'number') -> (AvroSchema fromString: (each at: 'INPUT')) fingerprint
				equals: (each at: 'number') -> (each at: 'fingerprint') asInteger ]
]

{ #category : 'tests' }
AvroSharedSchemaTest >> testNumberThatBeginsWithZero [
	"The case that the file has turned off, with a question about its size. JSON has no such number."

	self should: [ AvroSchema fromString: '{"type":"fixed", "name":"foo", "size":015}' ] raise: AvroJsonError
]

{ #category : 'tests' }
AvroSharedSchemaTest >> testSchemaFilesPrintWhatTheyMean [

	#( #( 'interop.avsc' ) #( 'weather.avsc' ) #( 'messageV1' 'test_schema.avsc' ) #( 'schemas' 'simple' 'schema.json' )
	   #( 'schemas' 'withUnion' 'schema.json' ) ) do: [ :path |
			| schema copy |
			schema := AvroSchema fromFile: (AvroRepository fileAt: #( 'avro-1.12.2' ) , path).
			copy := AvroSchema fromString: schema prettyJsonString.
			self assert: copy equals: schema.
			self assert: copy canonicalForm equals: schema canonicalForm ]
]
