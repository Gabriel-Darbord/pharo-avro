"
I read what the Python packages avro and fastavro wrote for random schemas, and write what python/random_comparison.py then reads with them.

The environment variable AVRO_COMPARISON names the directory that the script made. Without it my tests are skipped.
"
Class {
	#name : 'AvroRandomComparisonTest',
	#superclass : 'TestCase',
	#category : 'Avro-Comparison',
	#package : 'Avro-Comparison'
}

{ #category : 'private' }
AvroRandomComparisonTest >> check: aBlock gives: anArray in: aString problems: aCollection [

	| result |
	result := [ aBlock value collect: [ :each | AvroTaggedValue tag: each ] as: Array ]
		          on: Error
		          do: [ :error | error class name , ': ' , error messageText asString ].
	result = anArray ifFalse: [
			aCollection add: ('Pharo, {1}: {2} instead of {3}' format: {
						 aString.
						 (AvroJsonWriter print: result).
						 (AvroJsonWriter print: anArray) }) ]
]

{ #category : 'accessing' }
AvroRandomComparisonTest >> defaultTimeLimit [

	^ 1 hour
]

{ #category : 'running' }
AvroRandomComparisonTest >> directory [

	^ (OSEnvironment current at: 'AVRO_COMPARISON' ifAbsent: [ self skip: 'AVRO_COMPARISON names no directory' ]) asFileReference
]

{ #category : 'running' }
AvroRandomComparisonTest >> eachLineOf: aString into: anotherString do: aBlock [
	"Evaluate the block with the JSON value of each line, and write the JSON value that it answers."

	self directory / aString binaryReadStreamDo: [ :bytes |
			| input |
			input := ZnCharacterReadStream on: bytes encoding: 'utf8'.
			(self directory / anotherString)
				ensureDelete;
				writeStreamDo: [ :output |
						[ input atEnd ] whileFalse: [
									output nextPutAll: (AvroJsonWriter print: (aBlock value: (AvroJsonReader parse: input nextLine))).
									output lf ] ] ]
]

{ #category : 'private' }
AvroRandomComparisonTest >> fileOf: aCollection schema: aSchema number: anInteger [

	| file |
	file := FileSystem memory / 'random.avro'.
	file avroWrite: aSchema do: [ :writer |
			anInteger even ifTrue: [ writer codecName: 'deflate' ].
			writer blockSize: 100.
			writer nextPutAll: aCollection ].
	^ file binaryReadStreamDo: [ :stream | stream upToEnd ]
]

{ #category : 'private' }
AvroRandomComparisonTest >> read: aByteArray writtenWith: aWriterSchema as: aReaderSchema [

	^ [
		  OrderedDictionary new
			  at: 'value' put: (AvroTaggedValue tag: (aReaderSchema decode: aByteArray writtenWith: aWriterSchema));
			  yourself ]
		  on: AvroDecodeError
		  do: [ :error |
				  OrderedDictionary new
					  at: 'error' put: error messageText;
					  yourself ]
]

{ #category : 'private' }
AvroRandomComparisonTest >> resultOfData: anEntry [
	"What the packages wrote has to be the values. My own bytes go into the answer, for the packages."

	| schema values plain problems data |
	problems := OrderedCollection new.
	schema := AvroSchema fromString: (anEntry at: 'schema').
	values := (anEntry at: 'values') collect: [ :each | AvroTaggedValue untag: each ].
	plain := (anEntry at: 'values') collect: [ :each | self withoutBranches: each ].
	#( 'avro' 'fastavro' ) do: [ :name |
			| written |
			written := anEntry at: name.
			(written at: 'data') doWithIndex: [ :bytes :index |
					self
						check: [ { (schema decode: (ByteArray readHexFrom: bytes)) } ]
						gives: { (plain at: index) }
						in: name , ' data'
						problems: problems ].
			(written at: 'file') ifNotNil: [ :bytes |
					self
						check: [ (AvroFileReader on: (ByteArray readHexFrom: bytes) readStream) upToEnd ]
						gives: plain
						in: name , ' file'
						problems: problems ] ].
	data := values collect: [ :each | schema encode: each ].
	self
		check: [ data collect: [ :each | schema decode: (schema bytesFromJson: (schema jsonFromBytes: each)) ] ]
		gives: plain
		in: 'JSON form'
		problems: problems.
	self
		check: [ values collect: [ :each | (AvroSchema fromString: schema jsonString) decode: (schema encode: each) ] ]
		gives: plain
		in: 'printed schema'
		problems: problems.
	^ OrderedDictionary new
		  at: 'number' put: (anEntry at: 'number');
		  at: 'problems' put: problems asArray;
		  at: 'canonical' put: schema canonicalForm;
		  at: 'fingerprint' put: schema fingerprintBytes hex;
		  at: 'data' put: (data collect: [ :each | each hex ]);
		  at: 'json' put: (data collect: [ :each | AvroJsonWriter print: (schema jsonFromBytes: each) ]);
		  at: 'file' put: (self fileOf: values schema: schema number: (anEntry at: 'number')) hex;
		  yourself
]

{ #category : 'private' }
AvroRandomComparisonTest >> resultOfPair: anEntry [

	| writer reader reasons |
	writer := AvroSchema fromString: (anEntry at: 'writer').
	reader := AvroSchema fromString: (anEntry at: 'reader').
	reasons := reader incompatibilitiesWith: writer.
	^ OrderedDictionary new
		  at: 'number' put: (anEntry at: 'number');
		  at: 'canRead' put: reasons isEmpty;
		  at: 'reasons' put: (reasons collect: [ :each | each kind , ': ' , each text ] as: Array);
		  at: 'results'
		  put: ((anEntry at: 'data') collect: [ :each | self read: (ByteArray readHexFrom: each) writtenWith: writer as: reader ]);
		  yourself
]

{ #category : 'tests' }
AvroRandomComparisonTest >> testData [

	self eachLineOf: 'data.jsonl' into: 'data-pharo.jsonl' do: [ :entry | self resultOfData: entry ]
]

{ #category : 'tests' }
AvroRandomComparisonTest >> testPairs [

	self eachLineOf: 'pairs.jsonl' into: 'pairs-pharo.jsonl' do: [ :entry | self resultOfPair: entry ]
]

{ #category : 'private' }
AvroRandomComparisonTest >> withoutBranches: aTaggedValue [

	aTaggedValue isArray ifTrue: [ ^ aTaggedValue collect: [ :each | self withoutBranches: each ] ].
	aTaggedValue isDictionary ifFalse: [ ^ aTaggedValue ].
	aTaggedValue at: 'branch' ifPresent: [ :branch | ^ self withoutBranches: branch second ].
	^ aTaggedValue collect: [ :each | self withoutBranches: each ]
]
