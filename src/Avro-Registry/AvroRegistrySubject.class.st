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
	"Answer a version, as an AvroRegisteredSchema. I ask for it once, until the registry gets forgetSubjects."

	^ registry subjectRequests
		  at: {
				  #version.
				  name.
				  aVersion }
		  ask: [
				  [ self registeredFrom: (registry documentAt: name version: aVersion) ]
					  on: Error
					  do: [ :error |
							  registry forgetDocumentAt: name version: aVersion.
							  error pass ] ]
]

{ #category : 'private' }
AvroRegistrySubject >> bodyFor: aSchema references: references [
	"The registry adds the text of the references to the schema, so a type cannot be in both."

	| printer body |
	printer := AvroSchemaPrinter new.
	references do: [ :each |
			| used |
			used := self schemaOf: each.
			self checkTypesOf: aSchema with: used from: each.
			printer knowTypesOf: used ].
	body := OrderedDictionary new.
	body at: 'schema' put: (AvroJsonWriter print: (printer jsonOf: aSchema)).
	references ifNotEmpty: [ body at: 'references' put: (references collect: [ :each | each asReference asJson ] as: Array) ].
	^ body
]

{ #category : 'private' }
AvroRegistrySubject >> checkTypesOf: aSchema with: aRegisteredSchema from: aReference [
	"Only the name of a type of the reference is sent, and I write messages with the type in the schema. When they differ, others read wrong values."

	| types |
	types := Dictionary new.
	aRegisteredSchema allSchemasDo: [ :each | each isNamed ifTrue: [ types at: each fullName put: each ] ].
	aSchema allSchemasDo: [ :each |
			each isNamed ifTrue: [
					types at: each fullName ifPresent: [ :type |
							((each hasSameCanonicalFormAs: type) and: [ each hasSameLogicalTypesAs: type ]) ifFalse: [
									^ AvroRegistryError signal:
										  ('the type {1} in the schema is not the one that the subject {2} has in version {3}' format: {
												   each fullName.
												   aReference asReference subject.
												   aReference asReference version }) ] ] ] ]
]

{ #category : 'accessing' }
AvroRegistrySubject >> compatibilityLevel [
	"Answer my own level, or the one of the registry when I have none."

	^ self ifMissing: [ registry compatibilityLevel ] do: [
			  self connection stringAt: 'compatibilityLevel' in: (self connection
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
AvroRegistrySubject >> compatibilityOf: aDictionary [
	"With the versions that my level names, which can be all of them. Karapace does not have this request: its 404 has no reason of its own. There, the request for the latest version looks at all that the level names. In Confluent's registry that one looks only at the latest."

	| path |
	path := {
		        'compatibility'.
		        'subjects'.
		        name.
		        'versions' }.
	^ [ self connection post: aDictionary to: path query: '?verbose=true' ]
		  on: AvroRegistryError
		  do: [ :error |
				  (error statusCode = 404 and: [ #( nil 404 ) includes: error errorCode ]) ifFalse: [ error pass ].
				  self connection post: aDictionary to: (path copyWith: 'latest') query: '?verbose=true' ]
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
				  version: (self connection numberAt: 'version' in: json)
				  id: (self connection numberAt: 'id' in: json)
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
	"Answer why the registry would refuse the schema as my next version, as the texts of the registry. There are none when it would accept it."

	^ self incompatibilitiesOf: aSchema references: #(  )
]

{ #category : 'comparing schemas' }
AvroRegistrySubject >> incompatibilitiesOf: aSchema references: references [
	"Any schema can be the first version."

	| body |
	body := self bodyFor: aSchema references: references.
	^ self ifMissing: [ #(  ) ] do: [
			  | json reasons |
			  json := self compatibilityOf: body.
			  (self connection booleanAt: 'is_compatible' in: json)
				  ifTrue: [ #(  ) ]
				  ifFalse: [
						  reasons := (json at: 'messages' ifAbsent: [ nil ]) ifNil: [ #(  ) ].
						  (self connection listFrom: reasons) ifEmpty: [ #( 'the registry does not say why' ) ] ] ]
]

{ #category : 'comparing schemas' }
AvroRegistrySubject >> isCompatible: aSchema [
	"Answer whether the registry would accept the schema as my next version."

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
	"The same for a schema that uses types of other subjects. Give an AvroRegisteredSchema or an AvroSchemaReference for each of these types: the text that I send then only has their names. A type that differs from the one in the registry is an AvroRegistryError."

	| json id |
	json := self connection post: (self bodyFor: aSchema references: references) to: {
			        'subjects'.
			        name.
			        'versions' }.
	id := self connection numberAt: 'id' in: json.
	^ self
		  remember: aSchema
		  version: (self versionIn: json)
		  id: id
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
	id := self connection numberAt: 'id' in: aDictionary.
	^ AvroRegisteredSchema
		  subject: self
		  version: (self connection numberAt: 'version' in: aDictionary)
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

{ #category : 'private' }
AvroRegistrySubject >> versionIn: aDictionary [
	"Answer the version, or nil when the registry does not say it or says null."

	^ aDictionary
		  at: 'version'
		  ifPresent: [ :value | value ifNotNil: [ self connection numberAt: 'version' in: aDictionary ] ]
		  ifAbsent: [ nil ]
]

{ #category : 'private' }
AvroRegistrySubject >> versionOf: aSchema references: references [
	"Many processes can want it at the same time."

	^ registry subjectRequests
		  at: {
				  #versionOf.
				  name.
				  aSchema.
				  references }
		  ask: [
				  (self find: aSchema references: references)
					  ifNil: [ AvroRegistryError signal: ('the subject {1} does not have this schema any more' format: { name }) ]
					  ifNotNil: [ :registered | registered version ] ]
]

{ #category : 'accessing' }
AvroRegistrySubject >> versions [
	"Answer the numbers of my versions."

	^ self connection listFrom: (self connection get: {
				   'subjects'.
				   name.
				   'versions' })
]
