"
I test files whose blocks are packed with Zstandard. The C library libzstd has to be on the computer.
"
Class {
	#name : 'AvroZstandardCodecTest',
	#superclass : 'TestCase',
	#category : 'Avro-Zstandard-Tests',
	#package : 'Avro-Zstandard-Tests'
}

{ #category : 'tests' }
AvroZstandardCodecTest >> testDamagedFiles [

	| original random |
	random := Random seed: 5.
	original := AvroRepository dataAt: #( 'avro-main' 'weather-zstd.avro' ).
	300 timesRepeat: [
			[ (AvroFileReader on: (AvroRepository damage: original with: random) readStream) upToEnd ]
				on: AvroError
				do: [ :error | self deny: error messageText isEmpty ] ].
	self should: [ AvroZstandardCodec new unpack: #[ 1 2 3 ] maximumSize: 100 ] raise: AvroDecodeError
]

{ #category : 'tests' }
AvroZstandardCodecTest >> testEmpty [

	| codec |
	codec := AvroZstandardCodec new.
	self assert: (codec unpack: (codec pack: #[  ]) maximumSize: 100) equals: #[  ]
]

{ #category : 'tests' }
AvroZstandardCodecTest >> testMaximumSize [
	"A megabyte of zeros is some bytes when it is packed."

	| codec packed |
	codec := AvroZstandardCodec new.
	packed := codec pack: (ByteArray new: 1000000).
	self assert: packed size < 1000.
	self assert: (codec unpack: packed maximumSize: 1000000) size equals: 1000000.
	self should: [ codec unpack: packed maximumSize: 999999 ] raise: AvroDecodeError
]

{ #category : 'tests' }
AvroZstandardCodecTest >> testSharedFile [

	| expected |
	expected := (AvroRepository fileAt: #( 'avro-1.12.2' 'weather.avro' )) avroReadDo: [ :reader | reader upToEnd ].
	self
		assert: ((AvroRepository fileAt: #( 'avro-main' 'weather-zstd.avro' )) avroReadDo: [ :reader | reader upToEnd ])
		equals: expected
]

{ #category : 'tests' }
AvroZstandardCodecTest >> testWriteAndRead [

	| file |
	file := FileSystem memory / 'numbers.avro'.
	file avroWrite: (AvroSchema fromString: '"int"') do: [ :writer |
			writer codecName: 'zstandard'.
			writer nextPutAll: (1 to: 100000) ].
	self assert: (file avroReadDo: [ :reader | reader codecName ]) equals: 'zstandard'.
	self assert: (file avroReadDo: [ :reader | reader upToEnd ]) equals: (1 to: 100000) asArray
]
