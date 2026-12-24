"
I have one value, nil, and it takes no byte.

```
(AvroSchema fromString: '""null""') encode: nil
```
"
Class {
	#name : 'AvroNullSchema',
	#superclass : 'AvroPrimitiveSchema',
	#category : 'Avro-Schemas',
	#package : 'Avro',
	#tag : 'Schemas'
}

{ #category : 'accessing' }
AvroNullSchema class >> typeName [
	^ 'null'
]

{ #category : 'testing' }
AvroNullSchema >> isNull [
	^ true
]

{ #category : 'reading' }
AvroNullSchema >> minimumSize [

	^ 0
]

{ #category : 'writing' }
AvroNullSchema >> plainRankOf: aValue in: anEncoder [

	^ aValue ifNil: [ 4 ] ifNotNil: [ 0 ]
]

{ #category : 'reading' }
AvroNullSchema >> readPlainFrom: aDecoder [

	^ nil
]

{ #category : 'reading' }
AvroNullSchema >> skipIn: aDecoder [
	"There is nothing to skip."

	
]

{ #category : 'writing' }
AvroNullSchema >> writePlain: aValue on: anEncoder [

	aValue ifNotNil: [ anEncoder fail: aValue isNot: 'nil' ]
]
