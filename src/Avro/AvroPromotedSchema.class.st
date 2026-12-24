"
I read a value of the writer and change it into one of the larger type that the reader has: an int or a long into a float or a double, and a string into bytes.

A number becomes a Float of 64 bits, also for a float: it keeps the digits that a float of 32 bits would lose. The other promotions need no class: an int is a long already, a float is a double, and a string is read from the bytes of the writer.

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

	^ readerSchema promote: (writerSchema readPlainFrom: aDecoder)
]
