"
I leave the blocks of a file as they are.

```
(AvroCodec named: 'null') pack: #[ 1 2 3 ]
```
"
Class {
	#name : 'AvroNullCodec',
	#superclass : 'AvroCodec',
	#category : 'Avro-Codecs',
	#package : 'Avro',
	#tag : 'Codecs'
}

{ #category : 'accessing' }
AvroNullCodec class >> codecName [

	^ 'null'
]

{ #category : 'packing' }
AvroNullCodec >> pack: aByteArray [

	^ aByteArray
]

{ #category : 'packing' }
AvroNullCodec >> unpack: aByteArray maximumSize: anInteger [

	^ aByteArray
]
