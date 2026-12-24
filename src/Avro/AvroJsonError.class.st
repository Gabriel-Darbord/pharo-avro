"
I am signalled for a text that is not JSON, or that is larger than the limits of AvroJsonReader. I know the line and the column where the reader stopped.

```
[ AvroJsonReader parse: '{""type"" ""int""}' ]
	on: AvroJsonError
	do: [ :error | error column ]
```
"
Class {
	#name : 'AvroJsonError',
	#superclass : 'AvroError',
	#instVars : [
		'line',
		'column'
	],
	#category : 'Avro-Errors',
	#package : 'Avro',
	#tag : 'Errors'
}

{ #category : 'accessing' }
AvroJsonError >> column [

	^ column
]

{ #category : 'accessing' }
AvroJsonError >> line [

	^ line
]

{ #category : 'accessing' }
AvroJsonError >> line: aLineNumber column: aColumnNumber [

	line := aLineNumber.
	column := aColumnNumber.
	place := 'line {1}, column {2}' format: {
			         line.
			         column }
]
