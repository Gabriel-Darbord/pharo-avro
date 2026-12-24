"
I pack the blocks of a file with Zstandard. I call the C library libzstd through LibZstd, from https://github.com/Gabriel-Darbord/pharo-zstd. The C library has to be on the computer.

```
(AvroCodec named: 'zstandard') pack: #[ 1 1 1 1 1 1 1 1 ]
```

What is unpacked can come from a stranger. The packed data often does not say how large it will be, and when it does, it can be wrong. I give the library a place for some bytes, and a place twice as large when that was too small, up to the maximum.
"
Class {
	#name : 'AvroZstandardCodec',
	#superclass : 'AvroCodec',
	#category : 'Avro-Zstandard',
	#package : 'Avro-Zstandard'
}

{ #category : 'accessing' }
AvroZstandardCodec class >> codecName [

	^ 'zstandard'
]

{ #category : 'private' }
AvroZstandardCodec >> isTooSmall: aResult [
	"libzstd answers its errors as negative numbers in the type of a size. Number 70 is ZSTD_error_dstSize_tooSmall, which its header promises to keep."

	^ aResult + 70 = (1 bitShift: Smalltalk vm wordSize * 8)
]

{ #category : 'private' }
AvroZstandardCodec >> library [

	^ LibZstd uniqueInstance
]

{ #category : 'packing' }
AvroZstandardCodec >> pack: aByteArray [

	^ self library compressBytes: aByteArray atLevel: 3
]

{ #category : 'packing' }
AvroZstandardCodec >> unpack: aByteArray maximumSize: anInteger [

	| size target result |
	size := aByteArray size * 4 max: 4096.
	[
		size := size min: anInteger.
		target := ByteArray new: size.
		result := self library
			          decompress: aByteArray
			          size: aByteArray size
			          into: target
			          capacity: size.
		(self isTooSmall: result) and: [ size < anInteger ] ] whileTrue: [ size := size * 2 ].
	(self isTooSmall: result) ifTrue: [
		AvroDecodeError signal: ('the block has more than {1} bytes when it is unpacked' format: { anInteger }) at: nil ].
	(self library isError: result) ifTrue: [
		AvroDecodeError signal: 'the data is not packed with Zstandard, or it is damaged' at: nil ].
	^ result = size
		  ifTrue: [ target ]
		  ifFalse: [ target first: result ]
]
