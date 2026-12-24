"
I read an int or a long of the writer as a float or a double.

The value is a Float of 64 bits in both cases: it keeps the digits that a float of 32 bits would lose. The other promotions need no class: a long is read from the bytes of an int, a string from those of bytes, and bytes from those of a string.

```
((AvroSchema fromString: '""double""') readerOf: (AvroSchema fromString: '""long""')) decode: #[ 2 ]
```
"
Class {
	#name : 'AvroPromotedSchema',
	#superclass : 'AvroResolvedSchema',
	#category : 'Avro-Resolution',
	#package : 'Avro',
	#tag : 'Resolution'
}

{ #category : 'reading' }
AvroPromotedSchema >> readPlainFrom: aDecoder [

	^ (writerSchema readPlainFrom: aDecoder) asFloat
]
