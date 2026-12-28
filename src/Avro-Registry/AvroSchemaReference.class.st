"
I say where a schema registry has a type that another schema uses only by its name: under which subject, and in which version.

```
AvroSchemaReference name: 'shop.Address' subject: 'address' version: 1
```

An AvroRegisteredSchema makes me with asReference.
"
Class {
	#name : 'AvroSchemaReference',
	#superclass : 'Object',
	#instVars : [
		'name',
		'subject',
		'version'
	],
	#category : 'Avro-Registry-Registry',
	#package : 'Avro-Registry',
	#tag : 'Registry'
}

{ #category : 'instance creation' }
AvroSchemaReference class >> fromJson: aDictionary [

	^ self name: (aDictionary at: 'name') subject: (aDictionary at: 'subject') version: (aDictionary at: 'version')
]

{ #category : 'instance creation' }
AvroSchemaReference class >> name: aString subject: aSubjectName version: anInteger [

	^ self new
		  setName: aString subject: aSubjectName version: anInteger;
		  yourself
]

{ #category : 'comparing' }
AvroSchemaReference >> = anObject [

	self == anObject ifTrue: [ ^ true ].
	^ self class = anObject class and: [
		  name = anObject name and: [ subject = anObject subject and: [ version = anObject version ] ] ]
]

{ #category : 'converting' }
AvroSchemaReference >> asJson [

	^ OrderedDictionary new
		  at: 'name' put: name;
		  at: 'subject' put: subject;
		  at: 'version' put: version;
		  yourself
]

{ #category : 'converting' }
AvroSchemaReference >> asReference [

	^ self
]

{ #category : 'comparing' }
AvroSchemaReference >> hash [

	^ (name hash bitXor: subject hash) bitXor: version hash
]

{ #category : 'accessing' }
AvroSchemaReference >> name [
	"The name of the type, with its namespace."

	^ name
]

{ #category : 'printing' }
AvroSchemaReference >> printOn: aStream [

	super printOn: aStream.
	aStream
		<< ' (';
		print: name;
		<< ' in ';
		print: subject;
		<< ' version ';
		print: version;
		<< ')'
]

{ #category : 'initialization' }
AvroSchemaReference >> setName: aString subject: aSubjectName version: anInteger [

	name := aString.
	subject := aSubjectName.
	version := anInteger
]

{ #category : 'accessing' }
AvroSchemaReference >> subject [

	^ subject
]

{ #category : 'accessing' }
AvroSchemaReference >> version [

	^ version
]
