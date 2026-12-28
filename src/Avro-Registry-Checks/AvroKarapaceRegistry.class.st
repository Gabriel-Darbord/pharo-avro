"
I am Karapace, a registry with the same interface as Confluent's. The script registry/karapace.sh starts me with TLS, a certificate of my own authority, and a user with a password.
"
Class {
	#name : 'AvroKarapaceRegistry',
	#superclass : 'AvroRealRegistry',
	#category : 'Avro-Registry-Checks-Containers',
	#package : 'Avro-Registry-Checks',
	#tag : 'Containers'
}

{ #category : 'accessing' }
AvroKarapaceRegistry >> authority [
	"The certificate of the authority that signed mine, in the form PEM."

	^ self container contentsOfFile: '/tmp/ca.pem'
]

{ #category : 'accessing' }
AvroKarapaceRegistry >> authorityFile [
	"OpenSSL reads the certificate from a file."

	| file |
	file := FileLocator temp / ('avro-registry-{1}.pem' format: { self container id }).
	file exists ifFalse: [ file binaryWriteStreamDo: [ :stream | stream nextPutAll: self authority ] ].
	^ file
]

{ #category : 'accessing' }
AvroKarapaceRegistry >> environment [

	^ {
		  ('REGISTRY_URL' -> ('https://localhost:{1}' format: { self port })).
		  ('REGISTRY_CA' -> '/tmp/ca.pem').
		  ('REGISTRY_USER' -> 'ana:s3=cret') }
]

{ #category : 'accessing' }
AvroKarapaceRegistry >> image [

	^ 'ghcr.io/aiven-open/karapace:6.2.4@sha256:005eda40272a09f34e60605ae40b1c205c0a5119164b8a090a51ad7f939f79f3'
]

{ #category : 'instance creation' }
AvroKarapaceRegistry >> newRegistry [

	| registry |
	registry := self newRegistryWithoutAuthority.
	registry tlsSettings certificateAuthoritiesFile: self authorityFile.
	^ registry
]

{ #category : 'instance creation' }
AvroKarapaceRegistry >> newRegistryWithoutAuthority [

	^ (AvroSchemaRegistry on: 'https://' , self address)
		  user: 'ana' password: 's3=cret';
		  yourself
]

{ #category : 'accessing' }
AvroKarapaceRegistry >> port [

	^ 8082
]

{ #category : 'running' }
AvroKarapaceRegistry >> prepareContainer: aContainer [
	"The script makes the certificate before it starts the registry."

	container := aContainer.
	aContainer run: 'until [ -s /tmp/registry.pid ]; do sleep 0.1; done'.
	super prepareContainer: aContainer
]

{ #category : 'accessing' }
AvroKarapaceRegistry >> script [

	^ 'karapace.sh'
]

{ #category : 'running' }
AvroKarapaceRegistry >> tearDown [

	container ifNotNil: [ self authorityFile ensureDelete ].
	super tearDown
]
