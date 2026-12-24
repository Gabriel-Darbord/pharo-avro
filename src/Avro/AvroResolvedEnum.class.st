"
I read a symbol of the writer. My symbols are those of the writer, but one that the reader does not have is replaced by the default of the reader, or by nil if there is none.
"
Class {
	#name : 'AvroResolvedEnum',
	#superclass : 'AvroResolvedSchema',
	#instVars : [
		'symbols'
	],
	#category : 'Avro-Resolution',
	#package : 'Avro',
	#tag : 'Resolution'
}

{ #category : 'reading' }
AvroResolvedEnum >> readPlainFrom: aDecoder [

	| symbol |
	symbol := writerSchema readPlainFrom: aDecoder.
	^ (symbols at: (writerSchema indexOfSymbol: symbol)) ifNil: [
			  AvroResolutionError
				  signalAll: { (AvroIncompatibility
						   kind: #enumSymbols
						   place: ''
						   reason: ('the enum {1} of the reader has neither the symbol {2} nor a default' format: {
									    readerSchema fullName.
									    symbol })) }
				  at: aDecoder place ]
]

{ #category : 'accessing' }
AvroResolvedEnum >> symbols: anArray [

	symbols := anArray
]
