"
I am a subject of a schema registry: a name with the versions of a schema. The values of a topic of Kafka usually have the subject 'topic-value', and its keys 'topic-key'.

```
| people schema |
people := (AvroSchemaRegistry on: 'http://localhost:8081') subject: 'people-value'.
schema := AvroSchema fromString: '""string""'.
people encode: 'Ada' as: schema.
people latest schema.
people encode: 'Grace'
```

I ask the registry each time for what can change there. Only encode: and its variants remember the latest version and the schemas that they registered. Send forgetSubjects to the registry to make them ask again.
"
Class {
	#name : 'AvroRegistrySubject',
	#superclass : 'Object',
	#instVars : [
		'registry',
		'name'
	],
	#category : 'Avro-Registry-Registry',
	#package : 'Avro-Registry',
	#tag : 'Registry'
}

{ #category : 'instance creation' }
AvroRegistrySubject class >> registry: anAvroSchemaRegistry name: aString [

	^ self new
		  setRegistry: anAvroSchemaRegistry name: aString;
		  yourself
]

{ #category : 'accessing' }
AvroRegistrySubject >> at: aVersion [
	"Answer a version, as an AvroRegisteredSchema. A version does not change, so I ask for it once."

	^ registry
		  requestAt: {
				  #version.
				  name.
				  aVersion }
		  ask: [ self registeredFrom: (registry documentAt: name version: aVersion) ]
]

{ #category : 'private' }
AvroRegistrySubject >> bodyFor: aSchema references: references [
	"The registry adds the text of the references to the schema, so a type cannot be in both."

	| printer body |
	printer := AvroSchemaPrinter new.
	references do: [ :each | printer knowTypesOf: (self schemaOf: each) ].
	body := OrderedDictionary new.
	body at: 'schema' put: (AvroJsonWriter print: (printer jsonOf: aSchema)).
	references ifNotEmpty: [ body at: 'references' put: (references collect: [ :each | each asReference asJson ] as: Array) ].
	^ body
]

{ #category : 'accessing' }
AvroRegistrySubject >> compatibilityLevel [
	"Answer my own level, or the one of the registry when I have none."

	^ self ifMissing: [ registry compatibilityLevel ] do: [
			  self connection valueAt: 'compatibilityLevel' in: (self connection
					   get: {
							   'config'.
							   name }
					   query: '?defaultToGlobal=true') ]
]

{ #category : 'accessing' }
AvroRegistrySubject >> compatibilityLevel: aString [
	"NONE, BACKWARD, FORWARD, FULL, or one of the last three with _TRANSITIVE."

	self connection put: { ('compatibility' -> aString) } asDictionary to: {
			'config'.
			name }
]

{ #category : 'private' }
AvroRegistrySubject >> connection [

	^ registry connection
]

{ #category : 'writing' }
AvroRegistrySubject >> encode: anObject [
	"Answer a message with the object as my latest version wants it. I ask for that version once."

	^ (registry subjectRequests at: name ask: [ self latest ]) encode: anObject
]

{ #category : 'writing' }
AvroRegistrySubject >> encode: anObject as: aSchema [
	"Answer a message with the object as the schema wants it. The first time I register the schema."

	^ (self registeredFor: aSchema) encode: anObject
]

{ #category : 'writing' }
AvroRegistrySubject >> encode: anObject mapper: aMapper [
	"Answer a message with an object of the classes that the AvroMapper has. The first time I register its schema."

	^ aMapper encodeFramed: anObject id: (self registeredFor: aMapper schema) id
]

{ #category : 'registering' }
AvroRegistrySubject >> find: aSchema [
	"Answer the schema as an AvroRegisteredSchema, or nil when none of my versions is this schema."

	^ self find: aSchema references: #(  )
]

{ #category : 'registering' }
AvroRegistrySubject >> find: aSchema references: references [

	| body |
	body := self bodyFor: aSchema references: references.
	^ self ifMissing: [ nil ] do: [
			  | json |
			  json := self connection post: body to: {
					          'subjects'.
					          name }.
			  self
				  remember: aSchema
				  version: (self connection valueAt: 'version' in: json)
				  id: (self connection valueAt: 'id' in: json)
				  references: references ]
]

{ #category : 'private' }
AvroRegistrySubject >> ifMissing: missingBlock do: aBlock [
	"Evaluate the first block when the registry does not have me, or the version or the schema that I ask for."

	^ aBlock
		  on: AvroRegistryError
		  do: [ :error |
				  (#( 40401 40402 40403 ) includes: error errorCode) ifFalse: [ error pass ].
				  missingBlock value ]
]

{ #category : 'comparing schemas' }
AvroRegistrySubject >> incompatibilitiesOf: aSchema [
	"Answer why the registry would refuse the schema after my latest version, as the texts of the registry. There are none when it would accept it."

	^ self incompatibilitiesOf: aSchema references: #(  )
]

{ #category : 'comparing schemas' }
AvroRegistrySubject >> incompatibilitiesOf: aSchema references: references [
	"Any schema can be the first version."

	| body |
	body := self bodyFor: aSchema references: references.
	^ self ifMissing: [ #(  ) ] do: [
			  | json |
			  json := self connection
				          post: body
				          to: {
						          'compatibility'.
						          'subjects'.
						          name.
						          'versions'.
						          'latest' }
				          query: '?verbose=true'.
			  (self connection valueAt: 'is_compatible' in: json)
				  ifTrue: [ #(  ) ]
				  ifFalse: [ (json at: 'messages' ifAbsent: [ #(  ) ]) ifEmpty: [ #( 'the registry does not say why' ) ] ] ]
]

{ #category : 'comparing schemas' }
AvroRegistrySubject >> isCompatible: aSchema [
	"Answer whether the registry would accept the schema after my latest version."

	^ (self incompatibilitiesOf: aSchema) isEmpty
]

{ #category : 'private' }
AvroRegistrySubject >> keyOf: aSchema [

	^ {
		  name.
		  aSchema }
]

{ #category : 'accessing' }
AvroRegistrySubject >> latest [
	"Answer the latest version, as an AvroRegisteredSchema."

	^ self registeredFrom: (self connection get: {
				   'subjects'.
				   name.
				   'versions'.
				   'latest' })
]

{ #category : 'accessing' }
AvroRegistrySubject >> name [

	^ name
]

{ #category : 'printing' }
AvroRegistrySubject >> printOn: aStream [

	super printOn: aStream.
	aStream
		<< ' (';
		print: name;
		<< ')'
]

{ #category : 'registering' }
AvroRegistrySubject >> register: aSchema [
	"Make the schema my latest version, unless I have it already. Answer it as an AvroRegisteredSchema. The registry refuses a schema that my compatibility level does not allow: the AvroRegistryError then has the statusCode 409."

	^ self register: aSchema references: #(  )
]

{ #category : 'registering' }
AvroRegistrySubject >> register: aSchema references: references [
	"The same for a schema that uses types of other subjects. Give an AvroRegisteredSchema or an AvroSchemaReference for each of these types: the text that I send then only has their names."

	| json |
	json := self connection post: (self bodyFor: aSchema references: references) to: {
			        'subjects'.
			        name.
			        'versions' }.
	^ self
		  remember: aSchema
		  version: (json at: 'version' ifAbsent: [ nil ])
		  id: (self connection valueAt: 'id' in: json)
		  references: references
]

{ #category : 'private' }
AvroRegistrySubject >> registeredFor: aSchema [

	^ registry subjectRequests at: (self keyOf: aSchema) ask: [
			  registry registersSchemas
				  ifTrue: [ self register: aSchema ]
				  ifFalse: [
						  (self find: aSchema) ifNil: [
							  AvroRegistryError signal: ('the subject {1} does not have this schema, and I may not register it' format: { name }) ] ] ]
]

{ #category : 'private' }
AvroRegistrySubject >> registeredFrom: aDictionary [
	"The number of the schema is known from now on, so nobody has to ask for it."

	| id |
	id := self connection valueAt: 'id' in: aDictionary.
	^ AvroRegisteredSchema
		  subject: self
		  version: (self connection valueAt: 'version' in: aDictionary)
		  id: id
		  schema: (registry requestAt: id ask: [ registry schemaFrom: aDictionary ])
		  references: (registry referencesIn: aDictionary)
]

{ #category : 'accessing' }
AvroRegistrySubject >> registry [

	^ registry
]

{ #category : 'private' }
AvroRegistrySubject >> remember: aSchema version: anIntegerOrNil id: anId references: references [
	"Messages with the schema can be written now, also when it has references, which encode:as: does not know."

	^ registry subjectRequests at: (self keyOf: aSchema) put: (AvroRegisteredSchema
			   subject: self
			   version: anIntegerOrNil
			   id: anId
			   schema: aSchema
			   references: (references collect: [ :each | each asReference ] as: Array))
]

{ #category : 'private' }
AvroRegistrySubject >> schemaOf: aReference [

	| reference |
	reference := aReference asReference.
	^ ((registry subject: reference subject) at: reference version) schema
]

{ #category : 'initialization' }
AvroRegistrySubject >> setRegistry: anAvroSchemaRegistry name: aString [

	registry := anAvroSchemaRegistry.
	name := aString
]

{ #category : 'accessing' }
AvroRegistrySubject >> versions [
	"Answer the numbers of my versions."

	^ self connection get: {
			  'subjects'.
			  name.
			  'versions' }
]
