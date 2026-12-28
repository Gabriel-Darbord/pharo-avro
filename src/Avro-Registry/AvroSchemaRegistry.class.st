"
I am the client of a schema registry with the REST interface of Confluent. Programs that send Avro through Kafka write only the number of the schema in a message. I ask the registry for the schema, and read the message.

```
| registry message |
registry := AvroSchemaRegistry on: 'http://localhost:8081'.
message := (registry subject: 'people-value') encode: 'Ada' as: (AvroSchema fromString: '""string""').
registry decode: message
```

A number always means the same schema, so I ask for it once and keep the schema. Many processes can use me at the same time.

When the registry is down I signal an AvroRegistryUnavailableError, and ask again the next time.
"
Class {
	#name : 'AvroSchemaRegistry',
	#superclass : 'Object',
	#instVars : [
		'connection',
		'store',
		'requests',
		'subjectRequests',
		'registersSchemas'
	],
	#category : 'Avro-Registry-Registry',
	#package : 'Avro-Registry',
	#tag : 'Registry'
}

{ #category : 'instance creation' }
AvroSchemaRegistry class >> on: aStringOrUrl [
	"The address begins with http:// or https://. It can have a path, and a user with a password."

	^ self new
		  setConnection: (AvroRegistryConnection on: aStringOrUrl);
		  yourself
]

{ #category : 'private' }
AvroSchemaRegistry >> askSchemaAt: anId [

	| json |
	json := [
		        connection get: {
				        'schemas'.
				        'ids'.
				        anId } ]
		        on: AvroRegistryError
		        do: [ :error |
				        error errorCode = 40403 ifFalse: [ error pass ].
				        AvroUnknownSchemaError new
					        key: anId;
					        signal: ('the schema registry has no schema with the number {1}' format: { anId }) ].
	^ self schemaFrom: json
]

{ #category : 'accessing' }
AvroSchemaRegistry >> compatibilityLevel [
	"What a new version has to be compatible with, for the subjects that do not say it themselves. For example BACKWARD: it can read data of the version before it."

	^ connection stringAt: 'compatibilityLevel' in: (connection get: #( 'config' ))
]

{ #category : 'accessing' }
AvroSchemaRegistry >> compatibilityLevel: aString [

	connection put: { ('compatibility' -> aString) } asDictionary to: #( 'config' )
]

{ #category : 'accessing' }
AvroSchemaRegistry >> connection [
	"What sends the requests, also those that I have no message for."

	^ connection
]

{ #category : 'reading' }
AvroSchemaRegistry >> decode: aMessage [
	"Answer the value of a message, with the schema that it was written with."

	^ store decode: aMessage
]

{ #category : 'reading' }
AvroSchemaRegistry >> decode: aMessage as: aSchema [
	"Answer the value of a message as one of your own schema."

	^ store decode: aMessage as: aSchema
]

{ #category : 'reading' }
AvroSchemaRegistry >> decode: aMessage mapper: aMapper [
	"Answer the value of a message as an object of the classes that the AvroMapper has."

	^ store decode: aMessage mapper: aMapper
]

{ #category : 'private' }
AvroSchemaRegistry >> documentAt: aSubjectName version: aVersion [
	"Answer the JSON values of a version. A schema can use one that was deleted since, so I ask for those too. Who finds that they are of no use sends forgetDocumentAt:version:."

	^ subjectRequests
		  at: {
				  aSubjectName.
				  aVersion }
		  ask: [
				  connection
					  get: {
							  'subjects'.
							  aSubjectName.
							  'versions'.
							  aVersion }
					  query: '?deleted=true' ]
]

{ #category : 'private' }
AvroSchemaRegistry >> forgetDocumentAt: aSubjectName version: aVersion [

	subjectRequests removeKey: {
			aSubjectName.
			aVersion }
]

{ #category : 'removing' }
AvroSchemaRegistry >> forgetSubjects [
	"Ask again for what can change in the registry: the versions of the subjects, and the numbers of the schemas that I registered. Who deletes a subject for ever can give its versions to other schemas. Schemas that I have by their number do not change."

	subjectRequests removeAll
]

{ #category : 'accessing - options' }
AvroSchemaRegistry >> headerAt: aString put: aValue [
	"Send a header with each request."

	connection headerAt: aString put: aValue
]

{ #category : 'initialization' }
AvroSchemaRegistry >> initialize [

	super initialize.
	requests := AvroRequestCache new.
	subjectRequests := AvroRequestCache new.
	registersSchemas := true.
	store := AvroSchemaStore new.
	store ifAbsent: [ :key | key isInteger ifTrue: [ self requestAt: key ask: [ self askSchemaAt: key ] ] ]
]

{ #category : 'printing' }
AvroSchemaRegistry >> printOn: aStream [

	super printOn: aStream.
	connection ifNotNil: [
			aStream
				<< ' on ';
				print: connection url ]
]

{ #category : 'private' }
AvroSchemaRegistry >> readReferencesIn: aDictionary with: aParser seen: references [
	"The parser has to know a type before the schema that uses it. Two schemas can use the same one."

	(self referencesIn: aDictionary) do: [ :each |
			((references anySatisfy: [ :other | other name = each name ]) or: [ (aParser typeNamed: each name) isNotNil ]) ifFalse: [
					| document |
					references add: each.
					document := self documentAt: each subject version: each version.
					self readReferencesIn: document with: aParser seen: references.
					aParser parseString: (connection stringAt: 'schema' in: document) ] ]
]

{ #category : 'private' }
AvroSchemaRegistry >> referencesIn: aDictionary [

	| references |
	references := (aDictionary at: 'references' ifAbsent: [ nil ]) ifNil: [ ^ #(  ) ].
	^ (connection listFrom: references) collect: [ :each |
			  AvroSchemaReference
				  name: (connection stringAt: 'name' in: each)
				  subject: (connection stringAt: 'subject' in: each)
				  version: (connection numberAt: 'version' in: each) ]
]

{ #category : 'testing' }
AvroSchemaRegistry >> registersSchemas [

	^ registersSchemas
]

{ #category : 'accessing - options' }
AvroSchemaRegistry >> registersSchemas: aBoolean [
	"Say whether encode:as: and encode:mapper: of a subject register a schema that the subject does not have. They do unless false is given: then they signal an AvroRegistryError."

	registersSchemas := aBoolean
]

{ #category : 'private' }
AvroSchemaRegistry >> requestAt: aKey ask: aBlock [

	^ requests at: aKey ask: aBlock
]

{ #category : 'accessing' }
AvroSchemaRegistry >> schemaAt: anId [
	"Answer the schema with this number. Signal an AvroUnknownSchemaError when the registry has none."

	^ store schemaAt: anId
]

{ #category : 'private' }
AvroSchemaRegistry >> schemaFrom: aDictionary [
	"The registry has accepted the schema, so the parser need not refuse a name or a default. A text can define a type of a reference again: Confluent's registry writes it so when the type is inside the one that the reference names. The type is only given when it is not Avro."

	| text type parser references |
	text := connection stringAt: 'schema' in: aDictionary.
	type := (aDictionary at: 'schemaType' ifAbsent: [ nil ]) ifNil: [ 'AVRO' ].
	type = 'AVRO' ifFalse: [
		^ AvroRegistryError signal: ('the schema in the registry is not one of Avro, its type is {1}' format: { type }) ].
	parser := AvroSchemaParser new
		          beLenient;
		          acceptSameDefinitions;
		          yourself.
	references := OrderedCollection new.
	^ [
		  self readReferencesIn: aDictionary with: parser seen: references.
		  parser parseString: text ]
		  on: Error
		  do: [ :error |
				  references do: [ :each | self forgetDocumentAt: each subject version: each version ].
				  error pass ]
]

{ #category : 'initialization' }
AvroSchemaRegistry >> setConnection: anAvroRegistryConnection [

	connection := anAvroRegistryConnection
]

{ #category : 'accessing' }
AvroSchemaRegistry >> subject: aString [
	"Answer the subject with this name, also when the registry does not have it yet."

	^ AvroRegistrySubject registry: self name: aString
]

{ #category : 'private' }
AvroSchemaRegistry >> subjectRequests [

	^ subjectRequests
]

{ #category : 'accessing' }
AvroSchemaRegistry >> subjects [
	"Answer the subjects that the registry has."

	^ (connection listFrom: (connection get: #( 'subjects' ))) collect: [ :each | self subject: each ]
]

{ #category : 'accessing - options' }
AvroSchemaRegistry >> timeout: aDuration [
	"How long a request can take, the connection included."

	connection timeout: aDuration
]

{ #category : 'accessing - options' }
AvroSchemaRegistry >> tlsSettings [
	"The H2ClientTLSSettings of my connections: which authorities I trust, and the certificate that I show."

	^ connection tlsSettings
]

{ #category : 'accessing - options' }
AvroSchemaRegistry >> token: aStringOrBlock [
	"Send a bearer token. A block is evaluated for each request, so it can answer a new token when the old one ends."

	connection token: aStringOrBlock
]

{ #category : 'accessing - options' }
AvroSchemaRegistry >> user: aString password: aPassword [
	"Use basic authentication. Without https, the password can be read on the network."

	connection user: aString password: aPassword
]
