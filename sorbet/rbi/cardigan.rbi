# typed: strict
# frozen_string_literal: true

module Cardigan
  ChildNode = T.type_alias { T.any(Cardigan::Element, Cardigan::Text, Cardigan::Raw) }
  Node = T.type_alias { T.any(Cardigan::Element, Cardigan::Text, Cardigan::Raw, String, Integer, Float) }
  ClassItem = T.type_alias { T.nilable(T.any(String, Symbol, Integer, Float, T::Boolean)) }
  ClassArg = T.type_alias { T.nilable(T.any(String, Symbol, Integer, Float, T::Boolean, T::Array[Cardigan::ClassItem])) }
  AttrValue = T.type_alias { Cardigan::ClassArg }
  Key = T.type_alias { T.nilable(T.any(String, Integer)) }
  RouteModule = T.type_alias { T::Module[T.anything] }
end
