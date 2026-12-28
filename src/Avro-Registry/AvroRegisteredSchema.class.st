"
I am a schema as a registry has it: under a subject, with a version there, and with the number that messages name.

```
| people registered |
people := (AvroSchemaRegistry on: 'http://localhost:8081') subject: 'people-value'.
registered := people register: (AvroSchema fromString: '""string""').
registered encode: 'Ada'
```

A schema that uses my type by its name is registered with asReference.
"
Class {
	#name : 'AvroRegisteredSchema',
	#superclass : 'Object',
	#instVars : [
		'subject',
		'version',
		'id',
		'schema',
		'references'
	],
	#category : 'Avro-Registry-Registry',
	#package : 'Avro-Registry',
	#tag : 'Registry'
}

{ #category : 'instance creation' }
AvroRegisteredSchema class >> subject: anAvroRegistrySubject version: anIntegerOrNil id: anId schema: aSchema references: references [

	^ self new
		  setSubject: anAvroRegistrySubject
		  version: anIntegerOrNil
		  id: anId
		  schema: aSchema
		  references: references;
		  yourself
]

{ #category : 'converting' }
AvroRegisteredSchema >> asReference [
	"What another schema gives to the registry to use my type by its name."

	schema isNamed ifFalse: [
		^ AvroRegistryError signal:
			  ('the schema of the subject {1} has no name, so no other schema can use it' format: { subject name }) ].
	^ AvroSchemaReference name: schema fullName subject: subject name version: self version
]

{ #category : 'writing' }
AvroRegisteredSchema >> encode: anObject [
	"Answer the message: my number, and the value."

	^ schema encodeFramed: anObject id: id
]

{ #category : 'accessing' }
AvroRegisteredSchema >> id [
	"The number that messages name."

	^ id
]

{ #category : 'printing' }
AvroRegisteredSchema >> printOn: aStream [

	super printOn: aStream.
	subject ifNil: [ ^ self ].
	aStream << ' ('.
	subject name printOn: aStream.
	version ifNotNil: [
			aStream
				<< ' version ';
				print: version ].
	aStream
		<< ', number ';
		print: id;
		<< ')'
]

{ #category : 'accessing' }
AvroRegisteredSchema >> references [
	"The types of other subjects that my schema uses, as AvroSchemaReferences."

	^ references
]

{ #category : 'accessing' }
AvroRegisteredSchema >> schema [

	^ schema
]

{ #category : 'initialization' }
AvroRegisteredSchema >> setSubject: anAvroRegistrySubject version: anIntegerOrNil id: anId schema: aSchema references: references_ [

	subject := anAvroRegistrySubject.
	version := anIntegerOrNil.
	id := anId.
	schema := aSchema.
	references := references_
]

{ #category : 'accessing' }
AvroRegisteredSchema >> subject [
	"The subject, as an AvroRegistrySubject."

	^ subject
]

{ #category : 'accessing' }
AvroRegisteredSchema >> version [
	"The version under my subject. Not every registry says it when it registers a schema, so I may have to ask."

	^ version ifNil: [ version := (subject find: schema references: references) version ]
]
