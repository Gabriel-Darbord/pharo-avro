"
I stand where the reader cannot read a value of the writer. In a union of the writer this is an error only when such a value comes.

```
| writer reader |
writer := AvroSchema fromString: '[""int"",""string""]'.
reader := AvroSchema fromString: '""int""'.
[ reader decode: #[ 2 2 65 ] writtenWith: writer ]
	on: AvroResolutionError
	do: [ :error | error messageText ]
```
"
Class {
	#name : 'AvroUnreadableSchema',
	#superclass : 'AvroResolvedSchema',
	#category : 'Avro-Resolution',
	#package : 'Avro',
	#tag : 'Resolution'
}

{ #category : 'reading' }
AvroUnreadableSchema >> readPlainFrom: aDecoder [

	^ self failIn: aDecoder
]
