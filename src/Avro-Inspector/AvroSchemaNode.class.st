"
I am a line in the tree that shows a schema: a field, the element of an array, the value of a map or a type of a union. My children are made when somebody opens me, because a schema can contain itself.

```
(AvroSchemaNode on: (AvroSchema fromString: '{""type"":""array"",""items"":""int""}')) children first typeText
```
"
Class {
	#name : 'AvroSchemaNode',
	#superclass : 'Object',
	#instVars : [
		'name',
		'schema',
		'field'
	],
	#category : 'Avro-Inspector',
	#package : 'Avro-Inspector'
}

{ #category : 'instance creation' }
AvroSchemaNode class >> field: aField [

	^ self new
		  setName: aField name schema: aField type field: aField;
		  yourself
]

{ #category : 'instance creation' }
AvroSchemaNode class >> name: aString schema: aSchema [

	^ self new
		  setName: aString schema: aSchema field: nil;
		  yourself
]

{ #category : 'instance creation' }
AvroSchemaNode class >> on: aSchema [

	^ self name: '' schema: aSchema
]

{ #category : 'accessing' }
AvroSchemaNode >> children [

	^ schema inspectorNodes
]

{ #category : 'accessing' }
AvroSchemaNode >> defaultText [

	^ (field isNotNil and: [ field hasDefault ])
		  ifTrue: [ AvroJsonWriter print: field default ]
		  ifFalse: [ '' ]
]

{ #category : 'accessing' }
AvroSchemaNode >> doc [
	"The documentation of the field, or else of its type."

	(field isNotNil and: [ field doc isNotNil ]) ifTrue: [ ^ field doc ].
	(schema isNamed and: [ schema doc isNotNil ]) ifTrue: [ ^ schema doc ].
	^ ''
]

{ #category : 'accessing' }
AvroSchemaNode >> name [

	^ name
]

{ #category : 'accessing' }
AvroSchemaNode >> schema [

	^ schema
]

{ #category : 'initialization' }
AvroSchemaNode >> setName: aString schema: aSchema field: aField [

	name := aString.
	schema := aSchema.
	field := aField
]

{ #category : 'accessing' }
AvroSchemaNode >> typeText [

	^ schema inspectorText
]
