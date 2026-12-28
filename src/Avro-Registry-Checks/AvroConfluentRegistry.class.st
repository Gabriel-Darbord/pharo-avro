"
I am the Schema Registry of Confluent, without TLS and without a password.
"
Class {
	#name : 'AvroConfluentRegistry',
	#superclass : 'AvroRealRegistry',
	#category : 'Avro-Registry-Checks-Containers',
	#package : 'Avro-Registry-Checks',
	#tag : 'Containers'
}

{ #category : 'accessing' }
AvroConfluentRegistry >> image [

	^ 'confluentinc/cp-schema-registry:8.4.1@sha256:fbc6b579ae0df2a978871653f868f6a6c398ebb305e53745a7b36dd13b8adc87'
]

{ #category : 'instance creation' }
AvroConfluentRegistry >> newRegistry [

	^ AvroSchemaRegistry on: 'http://' , self address
]

{ #category : 'accessing' }
AvroConfluentRegistry >> port [

	^ 8081
]

{ #category : 'accessing' }
AvroConfluentRegistry >> script [

	^ 'confluent.sh'
]
