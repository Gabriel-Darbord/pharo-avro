"
I run the checks with Karapace, and those of TLS and of the password.
"
Class {
	#name : 'AvroKarapaceRegistryTest',
	#superclass : 'AvroRealRegistryTestCase',
	#category : 'Avro-Registry-Checks-Checks',
	#package : 'Avro-Registry-Checks',
	#tag : 'Checks'
}

{ #category : 'accessing' }
AvroKarapaceRegistryTest class >> realRegistry [

	^ AvroKarapaceRegistry
]

{ #category : 'tests' }
AvroKarapaceRegistryTest >> testUnknownAuthority [
	"Nothing is sent to a server whose certificate cannot be checked."

	self should: [ self realRegistry newRegistryWithoutAuthority subjects ] raise: AvroRegistryUnavailableError
]

{ #category : 'tests' }
AvroKarapaceRegistryTest >> testWrongPassword [

	registry user: 'ana' password: 'secret'.
	self
		should: [ registry subjects ]
		raise: AvroRegistryError
		withExceptionDo: [ :error | self assert: error statusCode equals: 401 ]
]
