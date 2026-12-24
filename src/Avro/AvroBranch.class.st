"
I am a value of a union together with the name of its branch: the name of the type, such as 'int', or the full name of a record, an enum or a fixed.

I am needed to write a value that fits more than one branch. A decoder answers me when it keepsBranches.

```
| schema |
schema := AvroSchema fromString: '[""float"",""double""]'.
schema encode: (AvroBranch named: 'float' value: 1.5)
```
"
Class {
	#name : 'AvroBranch',
	#superclass : 'Object',
	#instVars : [
		'name',
		'value'
	],
	#category : 'Avro-Binary',
	#package : 'Avro',
	#tag : 'Binary'
}

{ #category : 'instance creation' }
AvroBranch class >> named: aString value: anObject [

	^ self new
		  setName: aString value: anObject;
		  yourself
]

{ #category : 'comparing' }
AvroBranch >> = anObject [

	^ self class = anObject class and: [ name = anObject name and: [ value = anObject value ] ]
]

{ #category : 'comparing' }
AvroBranch >> hash [

	^ name hash bitXor: value hash
]

{ #category : 'accessing' }
AvroBranch >> name [

	^ name
]

{ #category : 'printing' }
AvroBranch >> printOn: aStream [

	aStream
		nextPutAll: name;
		nextPut: $:;
		space;
		print: value
]

{ #category : 'initialization' }
AvroBranch >> setName: aString value: anObject [

	name := aString.
	value := anObject
]

{ #category : 'accessing' }
AvroBranch >> value [

	^ value
]
