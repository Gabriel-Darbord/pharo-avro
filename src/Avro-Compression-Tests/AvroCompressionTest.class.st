"
I test files whose blocks are packed with the codecs of pharo-compression: snappy, bzip2 and xz.
"
Class {
	#name : 'AvroCompressionTest',
	#superclass : 'TestCase',
	#category : 'Avro-Compression-Tests',
	#package : 'Avro-Compression-Tests'
}

{ #category : 'tests' }
AvroCompressionTest >> codecs [

	^ #( 'snappy' 'bzip2' 'xz' ) collect: [ :each | AvroCodec named: each ]
]

{ #category : 'tests' }
AvroCompressionTest >> numbersUpTo: anInteger packedWith: aCodec [

	| file |
	file := FileSystem memory / 'numbers.avro'.
	file avroWrite: (AvroSchema fromString: '"int"') do: [ :writer |
			writer codecName: aCodec name.
			writer nextPutAll: (1 to: anInteger) ].
	^ file binaryReadStreamDo: [ :stream | stream upToEnd ]
]

{ #category : 'tests' }
AvroCompressionTest >> testDamagedFiles [

	| random |
	random := Random seed: 5.
	self codecs do: [ :codec |
			| original |
			original := self numbersUpTo: 1000 packedWith: codec.
			100 timesRepeat: [
					[ (AvroFileReader on: (AvroRepository damage: original with: random) readStream) upToEnd ]
						on: AvroError
						do: [ :error | self deny: error messageText isEmpty ] ] ]
]

{ #category : 'tests' }
AvroCompressionTest >> testEmpty [

	self codecs do: [ :codec | self assert: (codec unpack: (codec pack: #[  ]) maximumSize: 100) equals: #[  ] ]
]

{ #category : 'tests' }
AvroCompressionTest >> testMaximumSize [
	"A megabyte of zeros is much smaller when it is packed."

	self codecs do: [ :codec |
			| packed |
			packed := codec pack: (ByteArray new: 1000000).
			self assert: packed size < 100000.
			self assert: (codec unpack: packed maximumSize: 1000000) size equals: 1000000.
			self should: [ codec unpack: packed maximumSize: 999999 ] raise: AvroDecodeError ]
]

{ #category : 'tests' }
AvroCompressionTest >> testSharedFile [

	| file |
	file := AvroRepository fileAt: #( 'avro-1.12.2' 'weather-snappy.avro' ).
	self assert: (file avroReadDo: [ :reader | reader codecName ]) equals: 'snappy'.
	self
		assert: (file avroReadDo: [ :reader | reader upToEnd ])
		equals: ((AvroRepository fileAt: #( 'avro-1.12.2' 'weather.avro' )) avroReadDo: [ :reader | reader upToEnd ])
]

{ #category : 'tests' }
AvroCompressionTest >> testWriteAndRead [

	self codecs do: [ :codec |
			| reader |
			reader := AvroFileReader on: (self numbersUpTo: 100000 packedWith: codec) readStream.
			self assert: reader codecName equals: codec name.
			self assert: reader upToEnd equals: (1 to: 100000) asArray ]
]
