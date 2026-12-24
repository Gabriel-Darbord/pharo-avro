"
I test that packed data is unpacked, and that damaged data gives an error at once.
"
Class {
	#name : 'AvroInflaterTest',
	#superclass : 'TestCase',
	#category : 'Avro-Tests-Files',
	#package : 'Avro-Tests',
	#tag : 'Files'
}

{ #category : 'helpers' }
AvroInflaterTest >> inflate: aByteArray [

	^ AvroInflater new
		  inflate: aByteArray
		  from: 1
		  to: aByteArray size
		  maximumSize: 1000000
]

{ #category : 'helpers' }
AvroInflaterTest >> pack: aByteArray [

	^ AvroDeflateCodec new pack: aByteArray
]

{ #category : 'tests' }
AvroInflaterTest >> testBytesWithoutOrder [
	"Such bytes are stored, or packed with the longest codes."

	| random data |
	random := Random seed: 7.
	data := ByteArray streamContents: [ :out | 70000 timesRepeat: [ out nextPut: (random nextInteger: 256) - 1 ] ].
	self assert: (self inflate: (self pack: data)) equals: data
]

{ #category : 'tests' }
AvroInflaterTest >> testCopyThatOverlaps [
	"One byte many times is a copy that begins one byte before its end."

	| data |
	data := ByteArray new: 5000 withAll: 7.
	self assert: (self inflate: (self pack: data)) equals: data
]

{ #category : 'tests' }
AvroInflaterTest >> testDistanceBeforeTheStart [
	"A block with fixed codes: length 3 at distance 1, when there is no byte yet."

	self should: [ self inflate: #[ 3 2 0 ] ] raise: AvroDecodeError
]

{ #category : 'tests' }
AvroInflaterTest >> testEmpty [

	self assert: (self inflate: (self pack: #[  ])) equals: #[  ]
]

{ #category : 'tests' }
AvroInflaterTest >> testLimit [
	"A small input can say that it has a lot of data."

	| packed |
	packed := self pack: (ByteArray new: 1000000).
	self
		assert: (AvroInflater new
				 inflate: packed
				 from: 1
				 to: packed size
				 maximumSize: 1000000) size
		equals: 1000000.
	self
		should: [
				AvroInflater new
					inflate: packed
					from: 1
					to: packed size
					maximumSize: 999999 ]
		raise: AvroDecodeError
]

{ #category : 'tests' }
AvroInflaterTest >> testManyKindsOfData [
	"Few and many different bytes, short and long pieces that come again, near and far."

	| random |
	random := Random seed: 11.
	#( 0 1 2 3 4 5 100 32767 32768 32769 70000 ) do: [ :size |
			#( 1 2 20 256 ) do: [ :kinds |
					| data |
					data := ByteArray new: size streamContents: [ :out |
							        [ out position < size ] whileTrue: [
									        | length start |
									        length := (random nextInteger: 400) min: size - out position.
									        (out position > 0 and: [ random next < 0.5 ])
										        ifTrue: [
												        start := random nextInteger: out position.
												        out nextPutAll: (out contents copyFrom: start to: (start + length - 1 min: out position)) ]
										        ifFalse: [ length timesRepeat: [ out nextPut: (random nextInteger: kinds) - 1 ] ] ] ].
					self assert: (self inflate: (self pack: data)) equals: data ] ]
]

{ #category : 'tests' }
AvroInflaterTest >> testPackedDataIsSmaller [

	| data |
	data := AvroRepository dataAt: #( 'avro-1.12.2' 'schema-tests.txt' ).
	self assert: (self pack: data) size * 3 < data size
]

{ #category : 'tests' }
AvroInflaterTest >> testStoredBlock [

	self assert: (self inflate: #[ 1 3 0 252 255 65 66 67 ]) equals: 'ABC' asByteArray.
	self should: [ self inflate: #[ 1 3 0 252 254 65 66 67 ] ] raise: AvroDecodeError
]

{ #category : 'tests' }
AvroInflaterTest >> testText [

	| data |
	data := AvroRepository dataAt: #( 'avro-1.12.2' 'interop.avsc' ).
	self assert: (self inflate: (self pack: data)) equals: data
]

{ #category : 'tests' }
AvroInflaterTest >> testTruncated [

	| packed |
	packed := self pack: (AvroRepository dataAt: #( 'avro-1.12.2' 'weather.avsc' )).
	0 to: packed size - 1 do: [ :size |
			self
				should: [
						AvroInflater new
							inflate: packed
							from: 1
							to: size
							maximumSize: 1000000 ]
				raise: AvroDecodeError ]
]

{ #category : 'tests' }
AvroInflaterTest >> testUnknownKindOfBlock [

	self should: [ self inflate: #[ 7 0 0 ] ] raise: AvroDecodeError
]
