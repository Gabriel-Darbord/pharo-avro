"
I run the cases that python/extract_cases.py of the repository took out of the tests of the Python package avro. Some of them ask for something else than this library does. They are in exceptions.json with the reason, and I also check that they still differ.
"
Class {
	#name : 'AvroPythonCaseTest',
	#superclass : 'TestCase',
	#category : 'Avro-Tests-Python',
	#package : 'Avro-Tests',
	#tag : 'Python'
}

{ #category : 'kinds' }
AvroPythonCaseTest >> canonical: aCase [

	^ self compare: (self schemaOf: aCase) canonicalForm with: (aCase at: 'canonical')
]

{ #category : 'helpers' }
AvroPythonCaseTest >> cases [

	^ (AvroRepository jsonAt: #( 'python' 'cases.json' )) at: 'cases'
]

{ #category : 'helpers' }
AvroPythonCaseTest >> casesOfKind: aString [

	^ self cases select: [ :each | (each at: 'kind') = aString ]
]

{ #category : 'helpers' }
AvroPythonCaseTest >> checkCasesOfKind: aString [
	"A case on the list of exceptions has to differ: if not, it does not belong there."

	| exceptions |
	exceptions := self exceptions.
	self assertEmpty:
		(((self casesOfKind: aString) collect: [ :each | (each at: 'number') -> (self differenceIn: each) ]) select: [ :each |
			 each value isNil = (exceptions includesKey: each key) ])
]

{ #category : 'running' }
AvroPythonCaseTest >> compare: aValue with: anExpectedValue [

	^ aValue = anExpectedValue ifFalse: [
			  '{1} instead of {2}' format: {
					  aValue printString.
					  anExpectedValue printString } ]
]

{ #category : 'helpers' }
AvroPythonCaseTest >> compatibility: aCase [

	| reader writer |
	writer := self schemaOf: aCase.
	reader := AvroSchema fromString: (aCase at: 'reader').
	^ self compare: (reader canRead: writer) with: (aCase at: 'compatible')
]

{ #category : 'kinds' }
AvroPythonCaseTest >> decoderOf: aCase [

	| decoder |
	decoder := AvroDecoder on: (ByteArray readHexFrom: (aCase at: 'bytes')).
	aCase at: 'limit' ifPresent: [ :limit | decoder maximumFreeValues: limit ].
	^ decoder
]

{ #category : 'running' }
AvroPythonCaseTest >> differenceIn: aCase [
	"Answer nil if this library does what the Python package did."

	| expected result |
	expected := aCase at: 'error' ifAbsent: [ nil ].
	result := [ self perform: ((aCase at: 'kind') , ':') asSymbol with: aCase ]
		          on: AvroError
		          do: [ :error | ^ (expected isNil or: [ expected = 'IgnoredLogicalType' ]) ifTrue: [ error messageText ] ].
	expected ifNil: [ ^ result ].
	^ expected = 'IgnoredLogicalType'
		  ifTrue: [ (self schemaOf: aCase) logicalType ifNotNil: [ 'the logical type is not ignored' ] ]
		  ifFalse: [ 'there is no error, but Python has ' , expected ]
]

{ #category : 'helpers' }
AvroPythonCaseTest >> exceptions [
	"The numbers of the cases that differ on purpose, each with its reason."

	| result |
	result := Dictionary new.
	(AvroRepository jsonAt: #( 'python' 'exceptions.json' )) do: [ :each |
		(each at: 'numbers') do: [ :number | result at: number put: (each at: 'reason') ] ].
	^ result
]

{ #category : 'kinds' }
AvroPythonCaseTest >> fingerprint: aCase [

	| schema algorithm |
	schema := self schemaOf: aCase.
	algorithm := aCase at: 'algorithm'.
	algorithm = 'CRC-64-AVRO' ifTrue: [ ^ self compare: schema fingerprintBytes hex with: (aCase at: 'fingerprint') ].
	algorithm = 'md5' ifTrue: [ ^ self compare: schema md5Fingerprint hex with: (aCase at: 'fingerprint') ].
	algorithm = 'sha256' ifTrue: [ ^ self compare: schema sha256Fingerprint hex with: (aCase at: 'fingerprint') ].
	^ AvroError signal: 'no fingerprint ' , algorithm
]

{ #category : 'kinds' }
AvroPythonCaseTest >> parse: aCase [

	| schema |
	schema := self schemaOf: aCase.
	^ self
		  compare: (AvroSchemaParser new
				   beLenient;
				   parseString: schema jsonString)
		  with: schema
]

{ #category : 'kinds' }
AvroPythonCaseTest >> read: aCase [

	| decoder schema value |
	decoder := self decoderOf: aCase.
	schema := self schemaOf: aCase.
	aCase at: 'reader' ifPresent: [ :reader | reader ifNotNil: [ schema := (AvroSchema fromString: reader) readerOf: schema ] ].
	value := decoder decode: schema.
	^ (self compare: (AvroTaggedValue tag: value) with: (aCase at: 'value' ifAbsent: [ nil ])) ifNil: [
		  self compare: decoder position - 1 with: (aCase at: 'size' ifAbsent: [ nil ]) ]
]

{ #category : 'running' }
AvroPythonCaseTest >> schemaOf: aCase [

	| parser |
	parser := AvroSchemaParser new.
	(aCase at: 'lenient' ifAbsent: [ false ]) ifTrue: [ parser beLenient ].
	^ parser parseString: (aCase at: 'schema')
]

{ #category : 'kinds' }
AvroPythonCaseTest >> skip: aCase [

	| decoder |
	decoder := self decoderOf: aCase.
	decoder skip: (self schemaOf: aCase).
	^ self compare: decoder position - 1 with: (aCase at: 'size' ifAbsent: [ nil ])
]

{ #category : 'tests' }
AvroPythonCaseTest >> testCanonicalForm [

	self checkCasesOfKind: 'canonical'
]

{ #category : 'tests' }
AvroPythonCaseTest >> testCompatibility [

	self checkCasesOfKind: 'compatibility'
]

{ #category : 'tests' }
AvroPythonCaseTest >> testFingerprint [

	self checkCasesOfKind: 'fingerprint'
]

{ #category : 'tests' }
AvroPythonCaseTest >> testParse [

	self checkCasesOfKind: 'parse'
]

{ #category : 'tests' }
AvroPythonCaseTest >> testRead [

	self checkCasesOfKind: 'read'
]

{ #category : 'tests' }
AvroPythonCaseTest >> testSkip [

	self checkCasesOfKind: 'skip'
]

{ #category : 'tests' }
AvroPythonCaseTest >> testTestsWithoutACase [
	"Some tests of the Python package give no case. The list with the reasons has each of them once, and no other."

	| listed |
	listed := (AvroRepository jsonAt: #( 'python' 'silent.json' )) flatCollect: [ :each |
			          self denyEmpty: (each at: 'reason').
			          each at: 'tests' ].
	self assert: listed sorted equals: ((AvroRepository jsonAt: #( 'python' 'cases.json' )) at: 'silent') sorted
]

{ #category : 'tests' }
AvroPythonCaseTest >> testWrite [

	self checkCasesOfKind: 'write'
]

{ #category : 'kinds' }
AvroPythonCaseTest >> write: aCase [

	^ self
		  compare: ((self schemaOf: aCase) encode: (AvroTaggedValue untag: (aCase at: 'value'))) hex
		  with: (aCase at: 'bytes' ifAbsent: [ nil ])
]
