"
I pack the blocks of a file with deflate, the format of RFC 1951, without the header and the checksum of zlib.

```
(AvroCodec named: 'deflate') pack: #[ 1 1 1 1 1 1 1 1 ]
```
"
Class {
	#name : 'AvroDeflateCodec',
	#superclass : 'AvroCodec',
	#category : 'Avro-Codecs',
	#package : 'Avro',
	#tag : 'Codecs'
}

{ #category : 'accessing' }
AvroDeflateCodec class >> codecName [

	^ 'deflate'
]

{ #category : 'packing' }
AvroDeflateCodec >> pack: aByteArray [

	| stream |
	stream := ZipWriteStream on: (ByteArray new: 100).
	stream
		nextPutAll: aByteArray;
		close.
	^ stream encodedStream contents
]

{ #category : 'packing' }
AvroDeflateCodec >> unpack: aByteArray maximumSize: anInteger [

	^ AvroInflater new
		  inflate: aByteArray
		  from: 1
		  to: aByteArray size
		  maximumSize: anInteger
]
